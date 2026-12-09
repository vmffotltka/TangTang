package com.ssafy.enjoytrip.batch.config;

import java.time.Duration;
import java.util.stream.Collectors;

import org.springframework.batch.core.BatchStatus;
import org.springframework.batch.core.job.JobExecution;
import org.springframework.batch.core.listener.JobExecutionListener;
import org.springframework.batch.infrastructure.item.ExecutionContext;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.batch.dao.NewsReportDao;
import com.ssafy.enjoytrip.batch.tasklet.CollectNewsTasklet;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** Job 이 끝나면 실행 결과를 로그로 남기고, 실패했으면 리포트를 FAILED 로 표시합니다. */
@Slf4j
@Component
@RequiredArgsConstructor
public class NewsReportJobListener implements JobExecutionListener {

	private final NewsReportDao reportDao;

	@Override
	public void afterJob(JobExecution jobExecution) {
		String steps = jobExecution.getStepExecutions().stream()
				.map(s -> String.format("%s=%s(read %d, filter %d, write %d)", s.getStepName(), s.getStatus(), s.getReadCount(),
						s.getFilterCount(), s.getWriteCount()))
				.collect(Collectors.joining(", "));
		long seconds = jobExecution.getStartTime() == null || jobExecution.getEndTime() == null ? -1
				: Duration.between(jobExecution.getStartTime(), jobExecution.getEndTime()).toSeconds();
		log.info("[뉴스 리포트] Job #{} {} ({}초) - {}", jobExecution.getId(), jobExecution.getStatus(), seconds, steps);

		if (jobExecution.getStatus() == BatchStatus.COMPLETED) return;
		ExecutionContext context = jobExecution.getExecutionContext();
		if (!context.containsKey(CollectNewsTasklet.REPORT_ID)) return; // 리포트 행을 만들기 전에 실패
		String reason = jobExecution.getAllFailureExceptions().stream().findFirst()
				.map(e -> e.getClass().getSimpleName() + ": " + e.getMessage()).orElse(jobExecution.getStatus().toString());
		reportDao.markFailed(context.getInt(CollectNewsTasklet.REPORT_ID), reason);
	}
}
