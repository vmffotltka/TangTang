package com.ssafy.enjoytrip.external;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.external.NewsFilter.RawNews;
import com.ssafy.enjoytrip.external.NewsFilter.Region;
import com.ssafy.enjoytrip.external.NewsFilter.RegionResult;
import com.ssafy.enjoytrip.model.dto.NewsDto;

class NewsFilterTest {

	private static final Region BUSAN = NewsFilter.REGIONS.get(1);
	private static final Region GANGWON = NewsFilter.REGIONS.get(3);

	private static RawNews raw(String title, String url, long time) {
		return new RawNews(title, "요약 " + title, url, time, "");
	}

	@Test
	void cleanText_removesTagsAndEntities() {
		assertEquals("부산 \"여행\" & 축제", NewsFilter.cleanText("<b>부산</b> &quot;여행&quot; &amp;   축제"));
		assertEquals("A'B", NewsFilter.cleanText("A&#39;B"));
		assertEquals("", NewsFilter.cleanText(null));
	}

	@Test
	void sourceOf_returnsHostWithoutWww() {
		assertEquals("seoul.co.kr", NewsFilter.sourceOf("https://www.seoul.co.kr/news/1"));
		assertEquals("", NewsFilter.sourceOf("not a url"));
	}

	@Test
	void toKstDate_usesKoreanTime() {
		// 2026-10-01 15:30 UTC = 2026-10-02 00:30 KST
		assertEquals(LocalDate.of(2026, 10, 2), NewsFilter.toKstDate(1790868600000L));
		assertEquals(null, NewsFilter.toKstDate(0));
	}

	@Test
	void titleSimilarity_sameEventIsHigh_differentIsLow() {
		assertTrue(NewsFilter.titleSimilarity("부산 불꽃축제 11월 개최 확정", "부산불꽃축제 11월 개최…관람석 예매") >= NewsFilter.DUPLICATE_THRESHOLD);
		assertTrue(NewsFilter.titleSimilarity("부산 불꽃축제 11월 개최 확정", "강릉 커피축제 개막") < NewsFilter.DUPLICATE_THRESHOLD);
	}

	@Test
	void select_keepsOnlyArticlesMentioningRegion() {
		List<NewsDto> picked = NewsFilter.select(List.of(new RegionResult(BUSAN, List.of(
				raw("부산 해운대 가을 여행", "https://a.com/1", 2),
				raw("서울 궁궐 야간 개장", "https://a.com/2", 1)))), List.of());
		assertEquals(1, picked.size());
		assertEquals("부산", picked.get(0).getRegion());
	}

	@Test
	void select_regionKeywordsIncludeCities() {
		List<NewsDto> picked = NewsFilter.select(List.of(new RegionResult(GANGWON, List.of(
				raw("속초 중앙시장 먹거리 투어", "https://a.com/1", 1)))), List.of());
		assertEquals(1, picked.size());
	}

	@Test
	void select_excludesAccidentNews() {
		List<NewsDto> picked = NewsFilter.select(List.of(new RegionResult(BUSAN, List.of(
				raw("부산 관광버스 추돌 사고", "https://a.com/1", 1)))), List.of());
		assertTrue(picked.isEmpty());
	}

	@Test
	void select_removesDuplicateUrlAndSameEvent() {
		List<NewsDto> picked = NewsFilter.select(List.of(new RegionResult(BUSAN, List.of(
				raw("부산 불꽃축제 11월 개최 확정", "https://a.com/1", 3),
				raw("부산 불꽃축제 11월 개최 확정", "https://a.com/1", 2),
				raw("부산불꽃축제 11월 개최…관람석 예매", "https://b.com/2", 1)))), List.of());
		assertEquals(1, picked.size());
	}

	@Test
	void select_skipsEventsAlreadySaved() {
		List<NewsDto> picked = NewsFilter.select(List.of(new RegionResult(BUSAN, List.of(
				raw("부산 불꽃축제 11월 개최 확정", "https://a.com/1", 1)))), List.of("부산불꽃축제 11월 개최…관람석 예매"));
		assertTrue(picked.isEmpty());
	}

	@Test
	void select_limitsPerRegionAndSortsNewestFirst() {
		List<RawNews> items = new ArrayList<>();
		String[] titles = { "부산 해운대 모래축제", "광안리 드론쇼 부산", "부산 감천문화마을 골목", "태종대 유람선 부산",
				"부산 송도 케이블카", "기장 멸치축제 부산", "부산 자갈치 시장 투어", "서면 야시장 부산" };
		for (int i = 0; i < titles.length; i++) items.add(raw(titles[i], "https://a.com/" + i, i));
		List<NewsDto> picked = NewsFilter.select(List.of(new RegionResult(BUSAN, items)), List.of());
		assertEquals(NewsFilter.PER_REGION, picked.size());
		for (int i = 1; i < picked.size(); i++) assertTrue(picked.get(i - 1).getPublishedAt() >= picked.get(i).getPublishedAt());
	}

	@Test
	void parseGoogleRss_splitsSourceFromTitle() {
		String xml = """
				<rss><channel><item>
				  <title>부산 가을 축제 총정리 - 부산일보</title>
				  <link>https://news.google.com/rss/articles/abc</link>
				  <pubDate>Thu, 01 Oct 2026 15:30:00 GMT</pubDate>
				  <description>&lt;a href="x"&gt;부산 가을 축제 총정리&lt;/a&gt;</description>
				  <source url="https://www.busan.com">부산일보</source>
				</item></channel></rss>
				""";
		List<RawNews> items = NewsCrawler.parseGoogleRss(xml);
		assertEquals(1, items.size());
		assertEquals("부산 가을 축제 총정리", items.get(0).title());
		assertEquals("부산일보", items.get(0).source());
		assertEquals("", items.get(0).description());
		assertEquals(1790868600000L, items.get(0).publishedAt());
	}
}
