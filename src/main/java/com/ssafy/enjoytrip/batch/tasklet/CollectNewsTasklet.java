package com.ssafy.enjoytrip.batch.tasklet;

import java.time.LocalDate;
import java.util.List;

import org.springframework.batch.core.job.parameters.JobParameters;
import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.StepExecution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.batch.dao.NewsReportDao;
import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.external.NewsCrawler;
import com.ssafy.enjoytrip.external.NewsFilter;
import com.ssafy.enjoytrip.model.dao.NewsDao;
import com.ssafy.enjoytrip.model.dto.NewsDto;

import lombok.extern.slf4j.Slf4j;

/**
 * Step 1. 수집 · 가공 · 저장 (F901, F902)
 * 1) 지역별 여행 뉴스를 크롤링 (네이버 뉴스 검색 API, 키가 없으면 Google 뉴스 RSS)
 * 2) 가공: HTML 태그 · 엔티티 제거, 지역 키워드가 없는 기사 · 사건사고 기사 제외, 같은 사건 기사(제목 유사도) 중복 제거 (NewsFilter)
 * 3) news 테이블에 저장 (같은 URL 은 건너뜀) 후, 리포트 행을 만들고 리포트에 담을 기사를 고름
 * 다음 Step 에는 reportId 를 넘깁니다. (Step ExecutionContext → Job ExecutionContext 로 승격)
 * 크롤링이 실패해도 이미 저장된 기사로 리포트를 만들 수 있게 Step 을 실패시키지 않고 사유만 남깁니다.
 */
@Slf4j
@Component
public class CollectNewsTasklet implements Tasklet {

	public static final String REPORT_ID = "reportId";

	private final NewsCrawler newsCrawler;
	private final NewsDao newsDao;
	private final NewsReportDao reportDao;
	private final int lookbackDays;
	private final int perRegion;

	public CollectNewsTasklet(NewsCrawler newsCrawler, NewsDao newsDao, NewsReportDao reportDao,
			@Value("${batch.news-report.lookback-days:7}") int lookbackDays,
			@Value("${batch.news-report.per-region:6}") int perRegion) {
		this.newsCrawler = newsCrawler;
		this.newsDao = newsDao;
		this.reportDao = reportDao;
		this.lookbackDays = Math.max(1, lookbackDays);
		this.perRegion = Math.max(1, perRegion);
	}

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) {
		StepExecution step = chunkContext.getStepContext().getStepExecution();
		JobParameters params = step.getJobParameters();
		LocalDate reportDate = params.getLocalDate(NewsReportJobParams.REPORT_DATE, LocalDate.now());

		NewsReport report = new NewsReport();
		report.setReportDate(reportDate);
		report.setTriggerType(params.getString(NewsReportJobParams.TRIGGER, NewsReportJobParams.SCHEDULE));
		report.setJobExecutionId(step.getJobExecution().getId());

		try {
			NewsCrawler.CrawlResult crawled = newsCrawler.crawl();
			int raw = crawled.results().stream().mapToInt(r -> r.items().size()).sum();
			List<NewsDto> picked = NewsFilter.select(crawled.results(), newsDao.listRecentTitles(200));
			int inserted = picked.isEmpty() ? 0 : newsDao.insertNews(picked);

			for (int i = 0; i < raw; i++) contribution.incrementReadCount();
			contribution.incrementFilterCount(raw - picked.size());
			contribution.incrementWriteCount(inserted);
			report.setSourceName(crawled.sourceName());
			report.setFoundCount(picked.size());
			report.setInsertedCount(inserted);
			log.info("[뉴스 리포트] 수집 {}건 → 가공 후 {}건 → 새로 저장 {}건 ({})", raw, picked.size(), inserted, crawled.sourceName());
		} catch (RuntimeException e) {
			report.setSourceName("수집 실패");
			report.setCollectMessage("크롤링 실패로 저장된 기사로만 리포트를 만듭니다: " + e.getMessage());
			log.warn("[뉴스 리포트] 크롤링 실패 - 저장된 기사로 계속합니다: {}", e.getMessage());
		}

		reportDao.insertReport(report);
		int articles = reportDao.insertItems(report.getReportId(), reportDate.minusDays(lookbackDays - 1L), reportDate, perRegion);
		reportDao.updateArticleCount(report.getReportId(), articles);
		log.info("[뉴스 리포트] #{} 기준일 {} - 최근 {}일 기사 {}건을 담음", report.getReportId(), reportDate, lookbackDays, articles);

		step.getExecutionContext().putInt(REPORT_ID, report.getReportId());
		return RepeatStatus.FINISHED;
	}
}
