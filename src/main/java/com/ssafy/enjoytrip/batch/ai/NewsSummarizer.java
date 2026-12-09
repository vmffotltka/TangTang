package com.ssafy.enjoytrip.batch.ai;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.batch.domain.NewsReportItem;
import com.ssafy.enjoytrip.external.NewsFilter;

import lombok.extern.slf4j.Slf4j;

/**
 * 기사 요약 · 번역 (F903)
 * - AI 로 전체 제목 · 요약(+영어 번역) · 지역별 요약 · 핵심어 · 기사 한 줄 요약을 한 번에 받습니다.
 * - 실패하면 ai-attempts 번까지 다시 부르고, 그래도 안 되면 규칙 기반 요약(제목 · 빈도 높은 낱말)으로 대체합니다.
 * - AI 응답은 항목마다 길이 · id 를 검사해, 맞지 않는 항목만 규칙 기반 값으로 바꿉니다.
 */
@Slf4j
@Component
public class NewsSummarizer {

	public record RegionSummary(String sidoCode, String region, int articleCount, String summary, List<String> keywords) {
	}

	/** aiUsed: 제목 · 전체 요약을 AI 가 썼는지. aiMessage: AI 를 (일부) 쓰지 못한 이유 */
	public record Result(String headline, String overview, String overviewEn, List<RegionSummary> regions,
			Map<Integer, String> oneLines, boolean aiUsed, String aiMessage) {
	}

	static final int HEADLINE_MAX = 60;
	static final int OVERVIEW_MAX = 800;
	static final int OVERVIEW_EN_MAX = 1200;
	static final int REGION_SUMMARY_MAX = 300;
	static final int KEYWORD_MAX = 15;
	static final int ONE_LINE_MAX = 100;
	private static final int CONTEXT_SUMMARY_MAX = 200;

	/** 핵심어로 쓰지 않을 낱말 */
	private static final Set<String> STOPWORDS = Set.of("여행", "관광", "관광객", "여행객", "오늘", "이번", "올해", "지난", "위해", "통해",
			"대한", "관련", "있는", "있다", "했다", "한다", "그리고", "기자", "뉴스", "사진", "제공", "지역", "최근", "가장", "함께", "진행",
			"개최", "운영", "예정", "모두", "이상", "다양한", "the", "and");
	/** 낱말 끝의 조사 하나를 떼고 셉니다 (부산의 → 부산) */
	private static final List<String> PARTICLES = List.of("에서", "으로", "까지", "부터", "은", "는", "이", "가", "을", "를", "의", "에",
			"도", "와", "과", "로");

	private final NewsSummaryAiClient aiClient;
	private final int attempts;

	public NewsSummarizer(NewsSummaryAiClient aiClient, @Value("${batch.news-report.ai-attempts:2}") int attempts) {
		this.aiClient = aiClient;
		this.attempts = Math.max(1, attempts);
	}

	public Result summarize(LocalDate reportDate, List<NewsReportItem> items) {
		Map<String, List<NewsReportItem>> byRegion = groupByRegion(items);
		Result fallback = fallback(reportDate, byRegion, items);
		if (items.isEmpty()) {
			return withMessage(fallback, "요약할 기사가 없어 AI 를 부르지 않았습니다.");
		}

		String lastError = "";
		for (int attempt = 1; attempt <= attempts; attempt++) {
			try {
				JsonNode answer = aiClient.call(context(reportDate, byRegion),
						schema(byRegion.keySet(), items.stream().map(NewsReportItem::getNewsId).collect(Collectors.toCollection(java.util.TreeSet::new))));
				return merge(answer, fallback, byRegion, items);
			} catch (NewsSummaryAiClient.AiCallException e) {
				lastError = e.getMessage();
				log.warn("뉴스 리포트 AI 요약 실패 ({}/{}): {}", attempt, attempts, lastError);
				if (!aiClient.isAvailable()) break; // 모델이 꺼져 있으면 다시 불러도 같음
				if (attempt < attempts) sleepBeforeRetry(attempt);
			}
		}
		return withMessage(fallback, lastError + " → 규칙 기반 요약으로 대체했습니다.");
	}

	// ------------------------------------------------------------------ AI 요청 · 응답

	private static Map<String, Object> context(LocalDate reportDate, Map<String, List<NewsReportItem>> byRegion) {
		List<Map<String, Object>> regions = new ArrayList<>();
		byRegion.forEach((region, list) -> regions.add(Map.of("region", region, "articles", list.stream().map(n -> {
			Map<String, Object> article = new LinkedHashMap<>();
			article.put("id", n.getNewsId());
			article.put("title", n.getTitle());
			article.put("summary", cut(n.getSummary(), CONTEXT_SUMMARY_MAX));
			article.put("source", n.getSource());
			article.put("date", n.getPublishDate() == null ? "" : n.getPublishDate().toString());
			return article;
		}).toList())));
		return Map.of("reportDate", reportDate.toString(), "regions", regions);
	}

	/**
	 * OpenAI Structured Outputs (strict) - 모든 속성 필수, 추가 속성 없음.
	 * 배열 길이를 기사 수 · 지역 수로 고정합니다. (고정하지 않으면 모델이 기사 한 줄 요약을 앞의 몇 건만 쓰고 멈춤)
	 */
	static Map<String, Object> schema(Set<String> regionNames, Set<Integer> articleIds) {
		var string = Map.of("type", "string");
		var region = Map.of("type", "object",
				"properties", Map.of("region", Map.of("type", "string", "enum", List.copyOf(regionNames)), "summary", string,
						"keywords", Map.of("type", "array", "items", string, "minItems", 1, "maxItems", 3)),
				"required", List.of("region", "summary", "keywords"), "additionalProperties", false);
		var article = Map.of("type", "object",
				"properties", Map.of("id", Map.of("type", "integer", "enum", List.copyOf(articleIds)), "oneLine", string),
				"required", List.of("id", "oneLine"), "additionalProperties", false);
		return Map.of("type", "object",
				"properties", Map.of("headline", string, "overview", string, "overviewEn", string,
						"regions", Map.of("type", "array", "items", region, "minItems", regionNames.size(), "maxItems", regionNames.size()),
						"articles", Map.of("type", "array", "items", article, "minItems", articleIds.size(), "maxItems", articleIds.size())),
				"required", List.of("headline", "overview", "overviewEn", "regions", "articles"), "additionalProperties", false);
	}

	/** AI 응답에서 쓸 수 있는 항목만 쓰고, 나머지는 규칙 기반 값 */
	static Result merge(JsonNode answer, Result fallback, Map<String, List<NewsReportItem>> byRegion, List<NewsReportItem> items) {
		List<String> problems = new ArrayList<>();

		String headline = text(answer, "headline", HEADLINE_MAX);
		String overview = text(answer, "overview", OVERVIEW_MAX);
		String overviewEn = text(answer, "overviewEn", OVERVIEW_EN_MAX);
		boolean aiUsed = headline != null && overview != null;
		if (!aiUsed) {
			problems.add("제목·전체 요약");
			headline = fallback.headline();
			overview = fallback.overview();
		}
		if (overviewEn == null) {
			if (aiUsed) problems.add("영어 번역");
			overviewEn = "";
		}

		Map<String, JsonNode> aiRegions = new HashMap<>();
		for (JsonNode node : answer.path("regions")) aiRegions.putIfAbsent(node.path("region").asText(""), node);
		List<RegionSummary> regions = new ArrayList<>();
		int regionFallbacks = 0;
		for (RegionSummary base : fallback.regions()) {
			JsonNode node = aiRegions.get(base.region());
			String summary = node == null ? null : text(node, "summary", REGION_SUMMARY_MAX);
			List<String> keywords = node == null ? List.of() : keywords(node.path("keywords"), base.region());
			if (summary == null || keywords.isEmpty()) {
				regionFallbacks++;
				regions.add(base);
			} else {
				regions.add(new RegionSummary(base.sidoCode(), base.region(), base.articleCount(), summary, keywords));
			}
		}
		if (regionFallbacks > 0) problems.add("지역 요약 " + regionFallbacks + "곳");

		Set<Integer> ids = items.stream().map(NewsReportItem::getNewsId).collect(Collectors.toSet());
		Map<Integer, String> oneLines = new LinkedHashMap<>(fallback.oneLines());
		int aiLines = 0;
		for (JsonNode node : answer.path("articles")) {
			int id = node.path("id").asInt(-1);
			String line = text(node, "oneLine", ONE_LINE_MAX);
			if (ids.contains(id) && line != null) {
				oneLines.put(id, line);
				aiLines++;
			}
		}
		if (aiLines < ids.size()) problems.add("기사 한 줄 요약 " + (ids.size() - aiLines) + "건");

		String message = problems.isEmpty() ? "" : "AI 응답 중 " + String.join(", ", problems) + "은(는) 규칙 기반 요약으로 대체했습니다.";
		return new Result(headline, overview, overviewEn, regions, oneLines, aiUsed, message);
	}

	/** 비었거나 max 보다 길면 null */
	private static String text(JsonNode node, String field, int max) {
		JsonNode value = node.path(field);
		if (!value.isTextual()) return null;
		String text = value.asText().strip();
		return text.isEmpty() || text.length() > max ? null : text;
	}

	private static List<String> keywords(JsonNode node, String region) {
		List<String> list = new ArrayList<>();
		for (JsonNode k : node) {
			String word = k.asText("").strip().replaceFirst("^#", "");
			if (!word.isEmpty() && word.length() <= KEYWORD_MAX && !word.equals(region) && !list.contains(word)) list.add(word);
			if (list.size() == 3) break;
		}
		return list;
	}

	// ------------------------------------------------------------------ 규칙 기반 요약 (AI 대체)

	static Result fallback(LocalDate reportDate, Map<String, List<NewsReportItem>> byRegion, List<NewsReportItem> items) {
		List<RegionSummary> regions = new ArrayList<>();
		byRegion.forEach((region, list) -> {
			String titles = list.stream().limit(2).map(n -> "「" + cut(n.getTitle(), 40) + "」").collect(Collectors.joining(", "));
			regions.add(new RegionSummary(list.getFirst().getSidoCode(), region, list.size(),
					"최근 기사 " + list.size() + "건. 주요 기사: " + titles, topWords(list, region, 3)));
		});

		Map<Integer, String> oneLines = new LinkedHashMap<>();
		for (NewsReportItem n : items) {
			String summary = n.getSummary() == null ? "" : n.getSummary().strip();
			oneLines.put(n.getNewsId(), cut(summary.isEmpty() ? n.getTitle() : summary, 80));
		}

		if (items.isEmpty()) {
			return new Result(reportDate + " 여행 뉴스: 새 기사 없음", "기준일까지 발행된 여행 기사를 찾지 못했습니다. 다음 수집 때 다시 정리합니다.", "",
					regions, oneLines, false, "");
		}
		RegionSummary top = regions.stream().max((a, b) -> Integer.compare(a.articleCount(), b.articleCount())).orElseThrow();
		List<String> words = topWords(items, "", 3);
		String headline = cut(reportDate + " 여행 뉴스 - " + top.region() + " 등 " + regions.size() + "개 지역 " + items.size() + "건", HEADLINE_MAX);
		String overview = String.format("%s 기준 여행 기사 %d건을 %d개 지역에서 모았습니다. 기사가 가장 많은 곳은 %s(%d건)입니다.%s",
				reportDate, items.size(), regions.size(), top.region(), top.articleCount(),
				words.isEmpty() ? "" : " 자주 나온 말은 " + words.stream().map(w -> "'" + w + "'").collect(Collectors.joining(", ")) + "입니다.");
		return new Result(headline, overview, "", regions, oneLines, false, "");
	}

	/** 제목 · 요약문에서 자주 나온 낱말 (조사 하나를 떼고, 지역 이름과 흔한 낱말은 뺌) */
	static List<String> topWords(List<NewsReportItem> items, String region, int limit) {
		Set<String> skip = new java.util.HashSet<>(STOPWORDS);
		NewsFilter.REGIONS.forEach(r -> {
			skip.add(r.name());
			skip.addAll(r.keywords());
		});
		if (!region.isEmpty()) skip.add(region);

		Map<String, Integer> counts = new HashMap<>();
		for (NewsReportItem n : items) {
			// 같은 기사 안에서 여러 번 나온 낱말은 한 번만
			Set<String> words = new java.util.LinkedHashSet<>();
			for (String token : (n.getTitle() + " " + n.getSummary()).split("[^가-힣A-Za-z0-9]+")) {
				String word = stripParticle(token);
				if (word.length() >= 2 && !word.matches("\\d+") && !skip.contains(word)) words.add(word);
			}
			words.forEach(w -> counts.merge(w, 1, Integer::sum));
		}
		return counts.entrySet().stream().filter(e -> e.getValue() >= 2)
				.sorted(Map.Entry.<String, Integer>comparingByValue().reversed().thenComparing(Map.Entry.comparingByKey()))
				.limit(limit).map(Map.Entry::getKey).toList();
	}

	static String stripParticle(String token) {
		for (String p : PARTICLES) {
			if (token.length() > p.length() + 1 && token.endsWith(p)) return token.substring(0, token.length() - p.length());
		}
		return token;
	}

	// ------------------------------------------------------------------ 도우미

	/** 지역 이름 → 기사 (listItems 순서: 지역 순서, 최신순 그대로) */
	static Map<String, List<NewsReportItem>> groupByRegion(List<NewsReportItem> items) {
		return items.stream().collect(Collectors.groupingBy(NewsReportItem::getRegion, LinkedHashMap::new, Collectors.toList()));
	}

	private static Result withMessage(Result r, String message) {
		return new Result(r.headline(), r.overview(), r.overviewEn(), r.regions(), r.oneLines(), r.aiUsed(), message);
	}

	static String cut(String text, int max) {
		if (text == null) return "";
		return text.length() <= max ? text : text.substring(0, max - 1) + "…";
	}

	private static void sleepBeforeRetry(int attempt) {
		try {
			Thread.sleep(1000L * attempt);
		} catch (InterruptedException e) {
			Thread.currentThread().interrupt();
		}
	}
}
