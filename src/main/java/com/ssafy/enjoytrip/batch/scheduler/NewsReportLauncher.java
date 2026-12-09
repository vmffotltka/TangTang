package com.ssafy.enjoytrip.batch.scheduler;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.concurrent.atomic.AtomicBoolean;

import org.springframework.batch.core.job.Job;
import org.springframework.batch.core.job.JobExecution;
import org.springframework.batch.core.job.parameters.JobParameters;
import org.springframework.batch.core.job.parameters.JobParametersBuilder;
import org.springframework.batch.core.launch.JobOperator;
import org.springframework.batch.infrastructure.item.ExecutionContext;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.batch.tasklet.CollectNewsTasklet;
import com.ssafy.enjoytrip.batch.tasklet.NewsReportJobParams;
import com.ssafy.enjoytrip.batch.tasklet.RenderPdfTasklet;
import com.ssafy.enjoytrip.exception.ServiceException;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * newsReportJob 실행 (스케줄러 · 관리자 API 공용)
 * - JobParameters: reportDate(기준일) + requestedAt(요청 시각) → 같은 날에도 다시 실행할 수 있는 새 JobInstance
 * - 한 번에 하나만: 실행 중에 또 요청하면 409
 * - JobOperator 는 동기 실행이라, 돌아오면 Job 이 끝난 상태입니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class NewsReportLauncher {

	public record LaunchResult(long jobExecutionId, String status, String exitDescription, Integer reportId, String pdfFile) {
	}

	private final JobOperator jobOperator;
	private final Job newsReportJob;
	private final AtomicBoolean running = new AtomicBoolean(false);

	public boolean isRunning() {
		return running.get();
	}

	public LaunchResult launch(LocalDate reportDate, String trigger) {
		if (!running.compareAndSet(false, true)) {
			throw new ServiceException(409, "뉴스 리포트를 만드는 중입니다. 잠시 후 다시 시도하세요.");
		}
		try {
			JobParameters params = new JobParametersBuilder()
					.addLocalDate(NewsReportJobParams.REPORT_DATE, reportDate)
					.addLocalDateTime(NewsReportJobParams.REQUESTED_AT, LocalDateTime.now())
					.addString(NewsReportJobParams.TRIGGER, trigger, false)
					.toJobParameters();
			log.info("[뉴스 리포트] Job 시작 - 기준일 {}, {}", reportDate, trigger);
			JobExecution execution = jobOperator.start(newsReportJob, params);

			ExecutionContext context = execution.getExecutionContext();
			Integer reportId = context.containsKey(CollectNewsTasklet.REPORT_ID) ? context.getInt(CollectNewsTasklet.REPORT_ID) : null;
			String pdfFile = context.containsKey(RenderPdfTasklet.PDF_FILE) ? context.getString(RenderPdfTasklet.PDF_FILE) : null;
			return new LaunchResult(execution.getId(), execution.getStatus().toString(),
					execution.getExitStatus().getExitDescription(), reportId, pdfFile);
		} catch (ServiceException e) {
			throw e;
		} catch (Exception e) {
			throw new ServiceException(500, "뉴스 리포트 Job 을 시작하지 못했습니다: " + e.getMessage(), e);
		} finally {
			running.set(false);
		}
	}
}
