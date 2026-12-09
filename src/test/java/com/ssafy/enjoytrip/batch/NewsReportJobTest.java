package com.ssafy.enjoytrip.batch;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.when;

import java.io.IOException;
import java.nio.file.Files;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;

import com.ssafy.enjoytrip.batch.ai.NewsSummaryAiClient;
import com.ssafy.enjoytrip.batch.dao.NewsReportDao;
import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.domain.NewsReportItem;
import com.ssafy.enjoytrip.batch.pdf.NewsReportPdfRenderer;
import com.ssafy.enjoytrip.batch.scheduler.NewsReportLauncher;
import com.ssafy.enjoytrip.batch.scheduler.NewsReportLauncher.LaunchResult;
import com.ssafy.enjoytrip.batch.tasklet.NewsReportJobParams;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.NewsCrawler;
import com.ssafy.enjoytrip.external.NewsFilter;
import com.ssafy.enjoytrip.external.NewsFilter.RawNews;
import com.ssafy.enjoytrip.external.NewsFilter.RegionResult;

/**
 * newsReportJob 전체 실행 (collect → summarize → renderPdf) - 실제 MySQL · Spring Batch JobRepository · PDF 파일.
 * 크롤러(외부 사이트)와 AI(외부 API)만 mock 으로 바꿉니다. Job 은 Step 마다 커밋하므로 끝나면 만든 행을 직접 지웁니다.
 */
@SpringBootTest(properties = { "report.dir=target/test-report", "batch.news-report.schedule-enabled=false" })
class NewsReportJobTest {

	private static final String URL_PREFIX = "https://batch-test.example/";

	@Autowired
	NewsReportLauncher launcher;
	@Autowired
	NewsReportDao reportDao;
	@Autowired
	JdbcTemplate jdbc;

	@MockitoBean
	NewsCrawler newsCrawler;
	@MockitoBean
	NewsSummaryAiClient aiClient;
	@MockitoSpyBean
	NewsReportPdfRenderer renderer;

	private final List<Integer> createdReports = new ArrayList<>();
	private final LocalDate today = LocalDate.now(ZoneId.of("Asia/Seoul"));

	@BeforeEach
	void aiOff() {
		when(aiClient.call(any(), any())).thenThrow(new NewsSummaryAiClient.AiCallException("AI 모델이 꺼져 있습니다."));
		when(aiClient.isAvailable()).thenReturn(false);
	}

	@AfterEach
	void cleanUp() {
		createdReports.forEach(id -> jdbc.update("delete from news_report where report_id = ?", id));
		jdbc.update("delete from news where url like ?", URL_PREFIX + "%");
	}

	/**
	 * 서울 기사 2건 + 사건사고 1건. 제목이 비슷하면(글자 2-gram 유사도) 같은 사건으로 보고 하나만 남기므로
	 * 제목은 서로 겹치는 글자가 거의 없게, URL 로만 실행마다 구분합니다.
	 */
	private NewsCrawler.CrawlResult crawled() {
		long seed = System.nanoTime();
		long now = System.currentTimeMillis();
		List<RawNews> seoul = List.of(
				new RawNews("서울 가나다마을 배치검증 축제", "<b>겨울</b> 행사", URL_PREFIX + seed + "/1", now, "테스트일보"),
				new RawNews("서울 하파타정원 야간개장 소식", "", URL_PREFIX + seed + "/2", now - 1000, "테스트일보"),
				new RawNews("서울 교통사고 발생", "", URL_PREFIX + seed + "/3", now, "테스트일보")); // 사건사고 → 걸러짐
		return new NewsCrawler.CrawlResult("테스트 RSS", List.of(new RegionResult(NewsFilter.REGIONS.getFirst(), seoul)));
	}

	private LaunchResult run() {
		LaunchResult result = launcher.launch(today, NewsReportJobParams.MANUAL);
		assertNotNull(result.reportId());
		createdReports.add(result.reportId());
		return result;
	}

	@Test
	@DisplayName("수집 → 가공(사건사고 제외) → 저장 → 규칙 기반 요약(AI 꺼짐) → PDF, reportId 가 Step 사이로 전달됨")
	void runsAllSteps() throws Exception {
		when(newsCrawler.crawl()).thenReturn(crawled());

		LaunchResult result = run();

		assertEquals("COMPLETED", result.status());
		NewsReport report = reportDao.getReport(result.reportId());
		assertEquals(NewsReport.COMPLETED, report.getStatus());
		assertEquals("manual", report.getTriggerType());
		assertEquals("테스트 RSS", report.getSourceName());
		assertEquals(2, report.getFoundCount());
		assertEquals(2, report.getInsertedCount());
		assertFalse(report.isAiUsed());
		assertTrue(report.getAiMessage().contains("규칙 기반"));
		assertEquals(result.pdfFile(), report.getPdfFile());
		assertTrue(Files.isRegularFile(renderer.getDir().resolve(report.getPdfFile())));
		assertTrue(Files.isRegularFile(renderer.getDir().resolve(NewsReportPdfRenderer.fileName(report, "json"))));

		List<NewsReportItem> items = reportDao.listItems(result.reportId());
		assertEquals(report.getArticleCount(), items.size());
		List<NewsReportItem> mine = items.stream().filter(i -> i.getUrl().startsWith(URL_PREFIX)).toList();
		assertEquals(2, mine.size());
		NewsReportItem festival = mine.stream().filter(i -> i.getUrl().endsWith("/1")).findFirst().orElseThrow();
		assertEquals("겨울 행사", festival.getSummary()); // 태그 제거
		assertTrue(items.stream().noneMatch(i -> i.getOneLine().isEmpty()));
		assertFalse(reportDao.listRegions(result.reportId()).isEmpty());
	}

	@Test
	@DisplayName("크롤링이 실패해도 Job 은 계속 - 저장된 기사로 리포트를 만들고 사유를 남김")
	void crawlFailureKeepsGoing() {
		when(newsCrawler.crawl()).thenThrow(new ServiceException(502, "Google 뉴스 RSS 오류 503"));

		LaunchResult result = run();

		assertEquals("COMPLETED", result.status());
		NewsReport report = reportDao.getReport(result.reportId());
		assertEquals("수집 실패", report.getSourceName());
		assertTrue(report.getCollectMessage().contains("503"));
		assertEquals(0, report.getInsertedCount());
	}

	@Test
	@DisplayName("PDF Step 이 실패하면 Job FAILED, 리스너가 리포트를 FAILED 로 표시하고 이유를 남김")
	void pdfFailureMarksFailed() throws Exception {
		when(newsCrawler.crawl()).thenReturn(crawled());
		doThrow(new IOException("디스크가 가득 찼습니다")).when(renderer).render(any(), any());

		LaunchResult result = run();

		assertEquals("FAILED", result.status());
		NewsReport report = reportDao.getReport(result.reportId());
		assertEquals(NewsReport.FAILED, report.getStatus());
		assertTrue(report.getErrorMessage().contains("디스크가 가득 찼습니다"), report.getErrorMessage());
		assertEquals(null, report.getPdfFile());
	}
}
