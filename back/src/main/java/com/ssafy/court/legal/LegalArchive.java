package com.ssafy.court.legal;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;

import org.springframework.core.io.ClassPathResource;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.algorithm.KoreanTokenizer;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.domain.LegalDoc;

/** 2025년 8월 보관본. 현행 조문 배치와 분리하고 문서별 벡터 대신 낱말별 문서 번호만 보관합니다. */
public final class LegalArchive {

	static final String VERSION = "2025-08";
	static final String IDEA_LAW = "부정경쟁방지 및 영업비밀보호에 관한 법률";
	public static final String IDEA_URL = "https://www.law.go.kr/lsLinkCommonInfo.do?lsJoLnkSeq=1029854161";
	public static final String IDEA_REF = IDEA_LAW + " 제2조";
	private static final Pattern BUSINESS = Pattern.compile("창업|사업|사업화|도용|가로채|가로챘|무단|영업|거래|공모|입찰|스타트업");
	private static final Pattern TITLE = Pattern.compile("^제\\d+조(?:의\\d+)?\\s*\\(([^)]{1,100})\\)");
	private static final Set<String> STOP = Set.of("친구", "상대방", "사람", "질문", "답변", "관련", "법률", "법령", "근거", "조문", "법적", "상담", "사실", "확인", "상황", "기록", "설명", "내용", "방법", "문제", "고민", "사항", "사용", "이용", "대해", "아는", "해당", "필요", "재판", "요청", "준비", "경우", "가상");
	private final List<LegalDoc> docs = new ArrayList<>();
	private final Map<String, LegalDoc> byKey = new HashMap<>();
	private final Map<String, Posting> terms = new HashMap<>();
	private final Set<String> names = new HashSet<>();

	private static final class Posting {
		int[] ids = new int[2];
		int size;

		void add(int id) {
			if (size > 0 && ids[size - 1] == id) return;
			if (size == ids.length) ids = Arrays.copyOf(ids, size * 2);
			ids[size++] = id;
		}
	}

	static LegalArchive load() {
		LegalArchive index = new LegalArchive();
		for (String name : List.of("articles", "additional", "regulations")) {
			var file = new ClassPathResource("legal/202508/" + name + ".jsonl");
			try (var reader = new BufferedReader(new InputStreamReader(file.getInputStream(), StandardCharsets.UTF_8))) {
				for (String line; (line = reader.readLine()) != null;) index.add(JsonUtil.tree(line));
			} catch (IOException e) {
				throw new IllegalStateException("법령 자료를 읽지 못했습니다: " + name, e);
			}
		}
		if (index.size() != 14163 || index.names.size() != 160) throw new IllegalStateException("법령 자료 건수 불일치");
		return index;
	}

	private void add(JsonNode row) {
		String law = row.path("lawName").asText(), ref = law + " " + row.path("article").asText();
		String text = row.path("text").asText(), url = row.path("sourceUrl").asText();
		if (text.isBlank() || !url.startsWith("https://www.law.go.kr/")) throw new IllegalStateException(ref);
		var titleMatch = TITLE.matcher(text);
		String title = titleMatch.find() ? titleMatch.group(1) : row.path("category").asText();
		int id = docs.size();
		LegalDoc doc = LegalDoc.builder().docId(-100000L - id).sourceKey(row.path("id").asText()).lawName(law).ref(ref)
				.title(title + " · 2025.08 자료").content(text).url(url).effectiveDate(row.path("effectiveOn").asText()).build();
		if (byKey.put(LegalCitations.keyOfRef(ref), doc) != null) throw new IllegalStateException("중복 조문 " + ref);
		docs.add(doc);
		names.add(law);
		for (String word : KoreanTokenizer.tokenize(title + " " + text)) {
			if (!STOP.contains(word) && word.length() <= 24) terms.computeIfAbsent(word, k -> new Posting()).add(id);
		}
	}

	int size() { return docs.size(); }
	Set<String> names() { return Set.copyOf(names); }
	LegalDoc find(String key) { return byKey.get(key); }

	/** 보관본 제2조에 생략된 제1호 차목을 공식 조문 요지로 보완합니다. 원본과 제2호 영업비밀 정의는 그대로 둡니다. */
	static boolean concernsIdea(String text) {
		return text.contains("아이디어") && BUSINESS.matcher(text).find();
	}

	LegalDoc ideaClause() {
		LegalDoc source = find(LegalCitations.keyOfRef(IDEA_REF));
		return LegalDoc.builder().docId(source.getDocId()).sourceKey(source.getSourceKey()).lawName(IDEA_LAW).ref(IDEA_REF)
				.title("제1호 차목 · 아이디어 부정 사용 (2026.05.28 시행 조문 요지)")
				.url(IDEA_URL)
				.content("제2조 제1호 차목 요지: 사업 제안 등 거래를 협의하거나 진행하면서 받은 유용한 기술·영업 아이디어에 경제적 가치가 있고, 제공 취지에 어긋나게 자기나 제삼자의 사업상 이익을 위해 부당하게 쓰거나 다른 사람에게 넘겨 쓰게 한 경우가 대상입니다. "
						+ "받을 때 이미 알았거나 업계에 널리 알려진 내용은 제외됩니다. 사적인 대화가 거래 협의에 해당하는지는 별도 확인해야 합니다.").build();
	}

	public static String expandName(String text) {
		return text.replace("부정경쟁방지법", IDEA_LAW);
	}

	List<LegalSearchService.Hit> search(String query, int limit, boolean strict) {
		String normalized = expandName(query);
		boolean idea = concernsIdea(normalized) || normalized.contains(IDEA_REF) && normalized.contains("차목");
		List<LegalSearchService.Hit> hits = new ArrayList<>();
		if (idea) hits.add(new LegalSearchService.Hit(ideaClause(), 1, null, null));
		for (var citation : LegalCitations.extract(normalized, names)) {
			LegalDoc exact = find(citation.key());
			if (exact != null && hits.stream().noneMatch(h -> h.doc().getRef().equals(exact.getRef())))
				hits.add(new LegalSearchService.Hit(exact, 1, null, null));
		}
		if (!hits.isEmpty()) return hits.stream().limit(limit).toList();

		double[] scores = new double[size()];
		for (String word : new HashSet<>(KoreanTokenizer.tokenize(normalized))) {
			Posting posting = terms.get(word);
			if (posting == null || posting.size > size() / 10) continue;
			double weight = Math.log((double) size() / posting.size);
			for (int i = 0; i < posting.size; i++) {
				int id = posting.ids[i];
				scores[id] += weight * (docs.get(id).getTitle().contains(word) ? 2 : 1);
			}
		}
		for (int i = 0; i < scores.length; i++) {
			if (scores[i] < (strict ? 8 : 6)) continue;
			double score = scores[i] / (scores[i] + 10);
			hits.add(new LegalSearchService.Hit(docs.get(i), score, score, null));
		}
		return hits.stream().sorted(Comparator.comparingDouble(LegalSearchService.Hit::score).reversed()).limit(limit).toList();
	}
}
