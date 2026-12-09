package com.ssafy.enjoytrip.batch.ai;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.io.IOException;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.batch.domain.NewsReportItem;
import com.ssafy.enjoytrip.util.JsonUtil;

/** NewsSummarizer (F903) - AI 응답 검사 · 재시도 · 규칙 기반 대체 (AI 는 mock) */
class NewsSummarizerTest {

	private static final LocalDate DATE = LocalDate.of(2026, 12, 9);

	private static NewsReportItem item(int id, String sidoCode, String region, String title, String summary) {
		NewsReportItem n = new NewsReportItem();
		n.setNewsId(id);
		n.setSidoCode(sidoCode);
		n.setRegion(region);
		n.setTitle(title);
		n.setSummary(summary);
		n.setSource("테스트일보");
		n.setPublishDate(DATE);
		return n;
	}

	private static final List<NewsReportItem> ITEMS = List.of(
			item(1, "11", "서울", "서울 빛축제 개막, 청계천 야경 명소", ""),
			item(2, "11", "서울", "서울 빛축제 주말 인파, 겨울 야경 여행", "빛축제 기간 연장"),
			item(3, "26", "부산", "부산 오륙도 스카이워크 겨울 바다", ""));

	@Test
	@DisplayName("AI 가 꺼져 있으면 한 번만 확인하고 규칙 기반 요약 - 지역 순서 · 기사 수 · 한 줄 요약 유지")
	void fallbackWhenAiOff() {
		NewsSummaryAiClient ai = mock(NewsSummaryAiClient.class);
		when(ai.call(any(), any())).thenThrow(new NewsSummaryAiClient.AiCallException("AI 모델이 꺼져 있습니다."));
		when(ai.isAvailable()).thenReturn(false);

		NewsSummarizer.Result r = new NewsSummarizer(ai, 3).summarize(DATE, ITEMS);

		verify(ai, times(1)).call(any(), any());
		assertFalse(r.aiUsed());
		assertTrue(r.aiMessage().contains("규칙 기반"));
		assertEquals(List.of("서울", "부산"), r.regions().stream().map(NewsSummarizer.RegionSummary::region).toList());
		assertEquals(2, r.regions().getFirst().articleCount());
		assertTrue(r.headline().contains("서울"), r.headline());
		assertEquals("빛축제 기간 연장", r.oneLines().get(2)); // 요약문이 있으면 요약문
		assertEquals("서울 빛축제 개막, 청계천 야경 명소", r.oneLines().get(1)); // 없으면 제목
		assertTrue(r.regions().getFirst().keywords().contains("빛축제"), r.regions().getFirst().keywords().toString());
	}

	@Test
	@DisplayName("AI 호출이 실패하면 ai-attempts 번까지 다시 부름")
	void retries() {
		NewsSummaryAiClient ai = mock(NewsSummaryAiClient.class);
		when(ai.call(any(), any())).thenThrow(new NewsSummaryAiClient.AiCallException("timeout"));
		when(ai.isAvailable()).thenReturn(true);

		NewsSummarizer.Result r = new NewsSummarizer(ai, 2).summarize(DATE, ITEMS);

		verify(ai, times(2)).call(any(), any());
		assertFalse(r.aiUsed());
		assertTrue(r.aiMessage().startsWith("timeout"));
	}

	@Test
	@DisplayName("기사가 없으면 AI 를 부르지 않음")
	void noItems() {
		NewsSummaryAiClient ai = mock(NewsSummaryAiClient.class);
		NewsSummarizer.Result r = new NewsSummarizer(ai, 2).summarize(DATE, List.of());
		verify(ai, never()).call(any(), any());
		assertTrue(r.regions().isEmpty());
		assertTrue(r.headline().contains("새 기사 없음"));
	}

	@Test
	@DisplayName("AI 응답: 맞는 항목은 쓰고, 너무 긴 지역 요약 · 없는 기사 id · 지역 이름 핵심어는 버림")
	void mergeValidatesEachPart() throws IOException {
		String json = """
				{ "headline": "겨울 야경과 바다", "overview": "서울은 빛축제, 부산은 겨울 바다.", "overviewEn": "Lights in Seoul, sea in Busan.",
				  "regions": [
				    { "region": "서울", "summary": "빛축제가 열립니다.", "keywords": ["서울", "빛축제", "야경", "청계천"] },
				    { "region": "부산", "summary": "%s", "keywords": ["오륙도"] } ],
				  "articles": [ { "id": 1, "oneLine": "청계천 빛축제 시작" }, { "id": 99, "oneLine": "없는 기사" } ] }
				""".formatted("가".repeat(NewsSummarizer.REGION_SUMMARY_MAX + 1));
		NewsSummaryAiClient ai = mock(NewsSummaryAiClient.class);
		when(ai.call(any(), any())).thenReturn(JsonUtil.parse(json));

		NewsSummarizer.Result r = new NewsSummarizer(ai, 1).summarize(DATE, ITEMS);

		assertTrue(r.aiUsed());
		assertEquals("겨울 야경과 바다", r.headline());
		assertEquals("Lights in Seoul, sea in Busan.", r.overviewEn());
		assertEquals(List.of("빛축제", "야경", "청계천"), r.regions().get(0).keywords()); // 지역 이름 빼고 3개
		assertTrue(r.regions().get(1).summary().startsWith("최근 기사 1건")); // 너무 길어 규칙 기반
		assertEquals("청계천 빛축제 시작", r.oneLines().get(1));
		assertFalse(r.oneLines().containsKey(99));
		assertEquals("빛축제 기간 연장", r.oneLines().get(2)); // AI 가 빠뜨린 기사는 규칙 기반
		assertTrue(r.aiMessage().contains("지역 요약 1곳"), r.aiMessage());
		assertTrue(r.aiMessage().contains("기사 한 줄 요약 2건"), r.aiMessage());
	}

	@Test
	@DisplayName("제목 · 전체 요약이 비면 aiUsed=false 로 규칙 기반 제목")
	void headlineMissing() throws IOException {
		NewsSummaryAiClient ai = mock(NewsSummaryAiClient.class);
		when(ai.call(any(), any())).thenReturn(JsonUtil.parse("""
				{ "headline": "", "overview": "", "overviewEn": "", "regions": [], "articles": [] }"""));
		NewsSummarizer.Result r = new NewsSummarizer(ai, 1).summarize(DATE, ITEMS);
		assertFalse(r.aiUsed());
		assertTrue(r.headline().startsWith("2026-12-09 여행 뉴스"));
	}

	@Test
	@DisplayName("스키마: 배열 길이를 지역 수 · 기사 수로 고정하고 기사 id 는 enum")
	@SuppressWarnings("unchecked")
	void schemaFixesArrayLength() {
		Map<String, Object> schema = NewsSummarizer.schema(Set.of("서울", "부산"), Set.of(1, 2, 3));
		Map<String, Object> props = (Map<String, Object>) schema.get("properties");
		Map<String, Object> articles = (Map<String, Object>) props.get("articles");
		Map<String, Object> regions = (Map<String, Object>) props.get("regions");
		assertEquals(3, articles.get("minItems"));
		assertEquals(3, articles.get("maxItems"));
		assertEquals(2, regions.get("maxItems"));
		assertEquals(false, schema.get("additionalProperties"));
	}

	@Test
	@DisplayName("핵심어: 조사를 떼고, 두 기사 이상에 나온 낱말만, 지역 이름 · 흔한 낱말 제외")
	void topWords() {
		assertEquals("부산", NewsSummarizer.stripParticle("부산의"));
		assertEquals("축제", NewsSummarizer.stripParticle("축제에서"));
		assertEquals("가", NewsSummarizer.stripParticle("가")); // 너무 짧으면 그대로
		List<String> words = NewsSummarizer.topWords(ITEMS, "", 5);
		assertTrue(words.contains("빛축제"), words.toString());
		assertFalse(words.contains("서울"));
		assertFalse(words.contains("여행"));
		assertFalse(words.contains("오륙도")); // 한 기사에만 나옴
	}
}
