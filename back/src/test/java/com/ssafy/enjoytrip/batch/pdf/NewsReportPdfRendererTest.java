package com.ssafy.enjoytrip.batch.pdf;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.domain.NewsReportItem;
import com.ssafy.enjoytrip.batch.domain.NewsReportRegion;
import com.ssafy.enjoytrip.util.JsonUtil;

/** NewsReportPdfRenderer (F904) - 한글 글꼴을 넣은 PDF · 데이터셋 JSON */
class NewsReportPdfRendererTest {

	@TempDir
	Path dir;

	private static NewsReport report() {
		NewsReport r = new NewsReport();
		r.setReportId(7);
		r.setReportDate(LocalDate.of(2026, 12, 9));
		r.setSourceName("Google 뉴스 RSS");
		r.setHeadline("겨울 야경 <특집> & 바다");
		r.setOverview("서울은 빛축제, 부산은 겨울 바다.");
		r.setOverviewEn("Lights in Seoul.");
		r.setAiUsed(true);
		r.setArticleCount(1);
		NewsReportRegion region = new NewsReportRegion();
		region.setSidoCode("11");
		region.setRegion("서울");
		region.setArticleCount(1);
		region.setSummary("빛축제가 열립니다.");
		region.setKeywords("빛축제,야경");
		r.setRegions(List.of(region));
		NewsReportItem item = new NewsReportItem();
		item.setNewsId(1);
		item.setSidoCode("11");
		item.setRegion("서울");
		item.setTitle("서울 빛축제 \"개막\"");
		item.setUrl("https://example.com/a?x=1&y=2");
		item.setPublishDate(LocalDate.of(2026, 12, 8));
		item.setOneLine("청계천 빛축제 시작");
		r.setItems(List.of(item));
		return r;
	}

	@Test
	@DisplayName("PDF 파일을 만들고 (쓰다 만 임시 파일은 남기지 않음) 이름은 enjoytrip-news-날짜-번호.pdf")
	void render() throws Exception {
		NewsReportPdfRenderer renderer = new NewsReportPdfRenderer(dir.toString());
		String name = renderer.render(report(), LocalDateTime.of(2026, 12, 9, 7, 0));

		assertEquals("enjoytrip-news-20261209-7.pdf", name);
		byte[] pdf = Files.readAllBytes(dir.resolve(name));
		assertEquals("%PDF", new String(pdf, 0, 4, StandardCharsets.US_ASCII));
		assertTrue(pdf.length > 5_000);
		try (var files = Files.list(dir)) {
			assertEquals(1, files.count());
		}
	}

	@Test
	@DisplayName("HTML: 기사 내용은 이스케이프, 영어 번역 · 핵심어 · 막대그래프 포함")
	void html() {
		String html = NewsReportPdfRenderer.html(report(), LocalDateTime.of(2026, 12, 9, 7, 0));
		assertTrue(html.contains("겨울 야경 &lt;특집&gt; &amp; 바다"));
		assertFalse(html.contains("<특집>"));
		assertTrue(html.contains("href=\"https://example.com/a?x=1&amp;y=2\""));
		assertTrue(html.contains("English summary"));
		assertTrue(html.contains("#빛축제"));
		assertTrue(html.contains("class=\"bar\" style=\"width:100%\""));
	}

	@Test
	@DisplayName("데이터셋 JSON: 기사 · 지역 요약 · AI 결과")
	void dataset() throws Exception {
		String name = new NewsReportPdfRenderer(dir.toString()).writeDataset(report());
		JsonNode json = JsonUtil.parse(Files.readString(dir.resolve(name)));
		assertEquals("enjoytrip-news-20261209-7.json", name);
		assertEquals("2026-12-09", json.path("reportDate").asText());
		assertEquals("빛축제", json.path("regions").get(0).path("keywords").get(0).asText());
		assertEquals("청계천 빛축제 시작", json.path("articles").get(0).path("oneLine").asText());
	}
}
