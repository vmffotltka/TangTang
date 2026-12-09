package com.ssafy.enjoytrip.batch.config;

import org.springframework.batch.core.job.Job;
import org.springframework.batch.core.job.builder.JobBuilder;
import org.springframework.batch.core.listener.ExecutionContextPromotionListener;
import org.springframework.batch.core.repository.JobRepository;
import org.springframework.batch.core.step.Step;
import org.springframework.batch.core.step.builder.StepBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.transaction.PlatformTransactionManager;

import com.ssafy.enjoytrip.batch.tasklet.CollectNewsTasklet;
import com.ssafy.enjoytrip.batch.tasklet.RenderPdfTasklet;
import com.ssafy.enjoytrip.batch.tasklet.SummarizeNewsTasklet;

/**
 * 여행 뉴스 데일리 리포트 Job (Spring Batch PJT)
 *
 * <pre>
 * newsReportJob
 *  ├─ collectNewsStep   : 크롤링 → 가공(정제 · 중복 제거) → news 저장 → 리포트 행 · 담을 기사   (F901, F902)
 *  ├─ summarizeNewsStep : 생성형 AI 요약 · 영어 번역, 실패 시 규칙 기반 요약 → DB 갱신          (F903)
 *  └─ renderPdfStep     : HTML → PDF (+ 데이터셋 JSON) → 파일 이름 DB 저장                     (F904)
 * </pre>
 *
 * Step 간 데이터는 reportId(와 pdfFile) 하나만 ExecutionContext 로 넘기고, 기사 · 요약 본문은 DB 에서 다시 읽습니다.
 * ExecutionContext 는 BATCH_*_EXECUTION_CONTEXT 테이블에 직렬화되므로 큰 데이터를 넣지 않기 위해서입니다.
 */
@Configuration
public class NewsReportJobConfig {

	public static final String JOB_NAME = "newsReportJob";

	@Bean
	public Job newsReportJob(JobRepository jobRepository, Step collectNewsStep, Step summarizeNewsStep, Step renderPdfStep,
			NewsReportJobListener jobListener) {
		return new JobBuilder(JOB_NAME, jobRepository)
				.listener(jobListener)
				.start(collectNewsStep)
				.next(summarizeNewsStep)
				.next(renderPdfStep)
				.build();
	}

	@Bean
	public Step collectNewsStep(JobRepository jobRepository, PlatformTransactionManager transactionManager,
			CollectNewsTasklet tasklet, ExecutionContextPromotionListener promotionListener) {
		return new StepBuilder("collectNewsStep", jobRepository)
				.tasklet(tasklet, transactionManager)
				.listener(promotionListener)
				.build();
	}

	@Bean
	public Step summarizeNewsStep(JobRepository jobRepository, PlatformTransactionManager transactionManager,
			SummarizeNewsTasklet tasklet) {
		return new StepBuilder("summarizeNewsStep", jobRepository)
				.tasklet(tasklet, transactionManager)
				.build();
	}

	@Bean
	public Step renderPdfStep(JobRepository jobRepository, PlatformTransactionManager transactionManager,
			RenderPdfTasklet tasklet, ExecutionContextPromotionListener promotionListener) {
		return new StepBuilder("renderPdfStep", jobRepository)
				.tasklet(tasklet, transactionManager)
				.listener(promotionListener)
				.build();
	}

	/** Step ExecutionContext 의 reportId · pdfFile 을 Step 이 끝날 때 Job ExecutionContext 로 올림 (다음 Step · 실행한 쪽이 읽음) */
	@Bean
	public ExecutionContextPromotionListener promotionListener() {
		ExecutionContextPromotionListener listener = new ExecutionContextPromotionListener();
		listener.setKeys(new String[] { CollectNewsTasklet.REPORT_ID, RenderPdfTasklet.PDF_FILE });
		listener.setStrict(false); // Step 마다 있는 키만 올림
		return listener;
	}
}
