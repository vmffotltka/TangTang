package com.ssafy.court.legal;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.domain.LegalDoc;

/**
 * 국가법령정보 API 의 조문 단위(JSON) → 검색 단위(LegalDoc).
 *
 * <pre>
 * 조문 전체가 MAX_CHARS 이하      → 조문 1개 = 1덩어리       (민법 제759조)
 * 길면 항마다                     → 항 1개 = 1덩어리         (공동주택관리법 제20조 제2항)
 * 항도 길고 호가 있으면 호마다    → 항 머리말 + 호 1개       (경범죄 처벌법 제3조 제1항 제21호)
 * 호가 짧은 목록이면 묶어서        → 항 머리말 + 호 여러 개   (국민건강증진법 제9조 제4항 - 금연구역 시설 목록)
 * </pre>
 *
 * 덩어리가 너무 크면 서로 다른 내용(인근소란 · 쓰레기 투기 · 새치기)이 한 벡터에 섞여 검색이 흐려지고,
 * 너무 작으면 "누가 · 무엇을" 문맥이 빠집니다. 그래서 항 · 호로 나눌 때도 조문 제목과 항 머리말을 붙입니다.
 */
public final class LawChunker {

	static final int MAX_CHARS = 700;
	/** 호 평균 길이가 이보다 짧으면 (시설 · 대상 목록) 호마다 나누지 않고 묶음 */
	static final int SHORT_ITEM = 60;
	private static final Pattern AMEND_NOTE = Pattern.compile("[<\\[](?:개정|신설|본조신설|전문개정|제목개정|종전|시행일)[^>\\]]*[>\\]]");
	private static final Pattern ITEM_NO = Pattern.compile("^(\\d+)(?:의(\\d+))?\\.");
	private static final Pattern ITEM_TITLE = Pattern.compile("^\\d+(?:의\\d+)?\\.\\s*\\(([^)]+)\\)");
	private static final String CIRCLED = "①②③④⑤⑥⑦⑧⑨⑩⑪⑫⑬⑭⑮⑯⑰⑱⑲⑳";

	private LawChunker() {
	}

	public static List<LegalDoc> chunk(String lawId, String lawName, JsonNode article) {
		String no = article.path("조문번호").asText();
		String branch = article.path("조문가지번호").asText("");
		String articleNo = branch.isBlank() ? no : no + "의" + branch; // 키 · 목록 비교용 "20의2"
		String articleRef = "제" + no + "조" + (branch.isBlank() ? "" : "의" + branch); // 표기 "제20조의2"
		String title = article.path("조문제목").asText("");
		String header = clean(article.path("조문내용").asText(""));
		String refBase = lawName + " " + articleRef;
		String url = "https://www.law.go.kr/법령/" + lawName.replace(" ", "") + "/" + articleRef;
		String effective = article.path("조문시행일자").asText(null);
		String key = lawId + ":" + articleNo;

		List<JsonNode> paragraphs = list(article.path("항"));
		List<LegalDoc> docs = new ArrayList<>();
		String whole = join(header, paragraphs.stream().map(LawChunker::paragraphText).toList());
		if (whole.length() <= MAX_CHARS || paragraphs.isEmpty()) {
			docs.add(doc(key, lawName, refBase, title, whole, url, effective));
			return docs;
		}
		boolean single = paragraphs.size() == 1;
		for (int i = 0; i < paragraphs.size(); i++) {
			JsonNode p = paragraphs.get(i);
			int pNo = paragraphNo(p.path("항번호").asText(""), i + 1);
			String pRef = single ? refBase : refBase + " 제" + pNo + "항";
			String pKey = key + ":" + pNo;
			String pText = join(header, List.of(paragraphText(p)));
			List<JsonNode> items = list(p.path("호"));
			if (pText.length() <= MAX_CHARS || items.isEmpty()) {
				docs.add(doc(pKey, lawName, pRef, title, pText, url, effective));
				continue;
			}
			String stem = clean(p.path("항내용").asText(""));
			if (averageLength(items) < SHORT_ITEM) {
				// "1. 국회의 청사 2. 정부 청사 ..." 같은 짧은 목록 - 호마다 나누면 거의 같은 덩어리 수십 개가 검색 상위를 채움
				docs.addAll(packItems(pKey, lawName, pRef, title, header, stem, items, url, effective));
				continue;
			}
			for (JsonNode item : items) {
				String itemText = itemText(item);
				if (itemText.isBlank() || itemText.matches("^\\d+(?:의\\d+)?\\.\\s*삭제.*")) continue;
				// 호번호 칸에는 "6." 만 있고 본문이 "6의2." 로 시작하는 가지 호가 있어 본문 앞머리를 우선합니다.
				Matcher num = ITEM_NO.matcher(itemText);
				String itemNo;
				String itemRef;
				if (num.find()) {
					itemNo = num.group(2) == null ? num.group(1) : num.group(1) + "의" + num.group(2);
					itemRef = "제" + num.group(1) + "호" + (num.group(2) == null ? "" : "의" + num.group(2));
				} else {
					itemNo = item.path("호번호").asText("").replace(".", "").strip();
					itemRef = "제" + itemNo + "호";
				}
				Matcher m = ITEM_TITLE.matcher(itemText);
				String itemTitle = m.find() ? title + " - " + m.group(1) : title;
				docs.add(doc(pKey + ":" + itemNo, lawName, pRef + " " + itemRef, itemTitle, join(header, List.of(stem, itemText)), url, effective));
			}
		}
		return docs;
	}

	/** 짧은 호를 MAX_CHARS 안에서 이어 붙여 묶습니다. 인용 표기는 항 단위 (제9조 제4항) */
	private static List<LegalDoc> packItems(String pKey, String lawName, String pRef, String title, String header, String stem,
			List<JsonNode> items, String url, String effective) {
		List<LegalDoc> out = new ArrayList<>();
		List<String> group = new ArrayList<>();
		int part = 1;
		int base = join(header, List.of(stem)).length();
		int size = base;
		for (JsonNode item : items) {
			String text = itemText(item);
			if (text.isBlank() || text.matches("^\\d+(?:의\\d+)?\\.\\s*삭제.*")) continue;
			if (!group.isEmpty() && size + text.length() + 1 > MAX_CHARS) {
				out.add(packed(pKey, part++, lawName, pRef, title, header, stem, group, url, effective));
				group = new ArrayList<>();
				size = base;
			}
			group.add(text);
			size += text.length() + 1;
		}
		if (!group.isEmpty()) out.add(packed(pKey, part, lawName, pRef, title, header, stem, group, url, effective));
		return out;
	}

	private static LegalDoc packed(String pKey, int part, String lawName, String pRef, String title, String header, String stem,
			List<String> group, String url, String effective) {
		List<String> body = new ArrayList<>();
		body.add(stem);
		body.addAll(group);
		return doc(pKey + ":p" + part, lawName, pRef, title, join(header, body), url, effective);
	}

	private static double averageLength(List<JsonNode> items) {
		return items.stream().mapToInt(i -> itemText(i).length()).average().orElse(0);
	}

	/** 개정 표시(&lt;개정 2017.8.9&gt;)와 여러 칸 공백을 지웁니다. */
	static String clean(String s) {
		if (s == null) return "";
		return AMEND_NOTE.matcher(s).replaceAll("").replaceAll("\\s+", " ").strip();
	}

	private static String paragraphText(JsonNode p) {
		List<String> parts = new ArrayList<>();
		parts.add(clean(p.path("항내용").asText("")));
		for (JsonNode item : list(p.path("호"))) parts.add(itemText(item));
		return String.join(" ", parts.stream().filter(s -> !s.isBlank()).toList());
	}

	private static String itemText(JsonNode item) {
		List<String> parts = new ArrayList<>();
		parts.add(clean(item.path("호내용").asText("")));
		for (JsonNode sub : list(item.path("목"))) parts.add(clean(sub.path("목내용").asText("")));
		return String.join(" ", parts.stream().filter(s -> !s.isBlank()).toList());
	}

	private static String join(String header, List<String> body) {
		List<String> parts = new ArrayList<>();
		if (!header.isBlank()) parts.add(header);
		body.stream().filter(s -> s != null && !s.isBlank()).forEach(parts::add);
		return String.join(" ", parts);
	}

	static int paragraphNo(String circled, int fallback) {
		String s = circled.strip();
		if (s.isEmpty()) return fallback;
		int idx = CIRCLED.indexOf(s.charAt(0));
		return idx >= 0 ? idx + 1 : fallback;
	}

	private static List<JsonNode> list(JsonNode node) {
		List<JsonNode> out = new ArrayList<>();
		if (node == null || node.isMissingNode() || node.isNull()) return out;
		if (node.isArray()) node.forEach(out::add);
		else out.add(node);
		return out;
	}

	private static LegalDoc doc(String key, String lawName, String ref, String title, String content, String url, String effective) {
		return LegalDoc.builder().sourceKey(key).lawName(lawName).ref(ref).title(title).content(content).url(url).effectiveDate(effective).build();
	}
}
