package com.ssafy.enjoytrip.batch.tasklet;

import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.StepExecution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.batch.ai.NewsSummarizer;
import com.ssafy.enjoytrip.batch.dao.NewsReportDao;
import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.domain.NewsReportItem;
import com.ssafy.enjoytrip.batch.domain.NewsReportRegion;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Step 2. AI 요약 · 번역 (F903)
 * 앞 Step 이 넘긴 reportId 의 기사들을 생성형 AI 로 요약(지역별 · 기사별 한 줄)하고, 전체 요약은 영어로도 번역합니다.
 * AI 가 실패해도 NewsSummarizer 가 규칙 기반 요약으로 바꿔 주므로, 결과는 항상 DB 에 남습니다. (ai_used, ai_message)
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class SummarizeNewsTasklet implements Tasklet {

	private final NewsReportDao reportDao;
	private final NewsSummarizer summarizer;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) {
		StepExecution step = chunkContext.getStepContext().getStepExecution();
		int reportId = step.getJobExecution().getExecutionContext().getInt(CollectNewsTasklet.REPORT_ID);
		NewsReport report = reportDao.getReport(reportId);
		List<NewsReportItem> items = reportDao.listItems(reportId);
		for (int i = 0; i < items.size(); i++) contribution.incrementReadCount();

		NewsSummarizer.Result result = summarizer.summarize(report.getReportDate(), items);

		List<NewsReportRegion> regions = result.regions().stream().map(s -> {
			NewsReportRegion r = new NewsReportRegion();
			r.setReportId(reportId);
			r.setSidoCode(s.sidoCode());
			r.setArticleCount(s.articleCount());
			r.setSummary(s.summary());
			r.setKeywords(String.join(",", s.keywords()));
			return r;
		}).toList();
		if (!regions.isEmpty()) reportDao.insertRegions(regions);
		result.oneLines().forEach((newsId, line) -> reportDao.updateItemOneLine(reportId, newsId, line));
		contribution.incrementWriteCount(regions.size() + result.oneLines().size());

		report.setHeadline(result.headline());
		report.setOverview(result.overview());
		report.setOverviewEn(result.overviewEn());
		report.setAiUsed(result.aiUsed());
		report.setAiMessage(result.aiMessage());
		report.setStatus(NewsReport.SUMMARIZED);
		reportDao.updateSummary(report);
		log.info("[뉴스 리포트] #{} 요약 완료 - {} ({}){}", reportId, result.headline(), result.aiUsed() ? "AI" : "규칙 기반",
				result.aiMessage().isEmpty() ? "" : " " + result.aiMessage());
		return RepeatStatus.FINISHED;
	}
}
