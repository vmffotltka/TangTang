package com.ssafy.court.batch.config;

import org.springframework.batch.core.job.Job;
import org.springframework.batch.core.job.builder.JobBuilder;
import org.springframework.batch.core.listener.ExecutionContextPromotionListener;
import org.springframework.batch.core.repository.JobRepository;
import org.springframework.batch.core.step.Step;
import org.springframework.batch.core.step.builder.StepBuilder;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.support.transaction.ResourcelessTransactionManager;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.transaction.PlatformTransactionManager;

import com.ssafy.court.batch.tasklet.AdvanceDebateTasklet;
import com.ssafy.court.batch.tasklet.AssignDefenderTasklet;
import com.ssafy.court.batch.tasklet.BatchKeys;
import com.ssafy.court.batch.tasklet.CollectNewsTasklet;
import com.ssafy.court.batch.tasklet.ConvertIssueTasklet;
import com.ssafy.court.batch.tasklet.ExportDatasetTasklet;
import com.ssafy.court.batch.tasklet.FindVerdictTargetsTasklet;
import com.ssafy.court.batch.tasklet.JudgeCasesTasklet;
import com.ssafy.court.batch.tasklet.LegalCorpusTasklets;
import com.ssafy.court.batch.tasklet.RankingTasklets;
import com.ssafy.court.batch.tasklet.RefineNewsTasklet;
import com.ssafy.court.batch.tasklet.RegisterCaseTasklet;
import com.ssafy.court.batch.tasklet.RenderWeeklyPdfTasklet;
import com.ssafy.court.batch.tasklet.SaveWeeklyReportTasklet;
import com.ssafy.court.batch.tasklet.SelectWeeklyCasesTasklet;
import com.ssafy.court.batch.tasklet.SummarizeWeeklyTasklet;

import lombok.RequiredArgsConstructor;

/**
 * Spring Batch Job 5종 (기획서 8장)
 *
 * <pre>
 * todayCaseJob       매일 07:00   collectNews → refineNews → convertIssue → registerCase → exportDataset   (F901, F902, F903, F905)
 * weeklyReportJob    매주 월 06:00 selectWeeklyCases → summarizeWeekly → renderWeeklyPdf → saveWeeklyReport (F903, F904, F905)
 * publicDefenderJob  10분마다     assignDefender → advanceDebate                                        (F905)
 * verdictJob         매시 정각     findVerdictTargets → judgeCases                                       (F905)
 * rankingJob         매일 04:00   eloSettle → wilsonRecalc → matchRate → precedentVector                 (F905)
 * </pre>
 *
 * Step 간 데이터는 각 Step 의 ExecutionContext 에 넣고 ExecutionContextPromotionListener 로 Job ExecutionContext 에 올려 전달합니다.
 * 큰 데이터(기사 본문, 판례집 내용)는 DB · 파일에 두고 id · 경로만 넘깁니다.
 *
 * Tasklet 은 AI 호출처럼 오래 걸리는 작업이 많아 Step 전체를 하나의 DB 트랜잭션으로 묶지 않습니다
 * (ResourcelessTransactionManager). 항목 단위로 저장하고, 실패한 항목만 skip 해 batch_log 에 남깁니다.
 * Step 실행 기록(BATCH_* 메타 테이블)은 JobRepository 가 따로 관리합니다.
 */
@Configuration
@RequiredArgsConstructor
public class BatchJobsConfig {

	public static final String TODAY_CASE = "todayCaseJob";
	public static final String WEEKLY_REPORT = "weeklyReportJob";
	public static final String PUBLIC_DEFENDER = "publicDefenderJob";
	public static final String VERDICT = "verdictJob";
	public static final String RANKING = "rankingJob";
	public static final String LEGAL_CORPUS = "legalCorpusJob";

	private final JobRepository jobRepository;
	private final BatchLogListener batchLogListener;
	private final PlatformTransactionManager stepTx = new ResourcelessTransactionManager();

	// ------------------------------------------------------------------ 오늘의 사건
	@Bean
	public Job todayCaseJob(CollectNewsTasklet collect, RefineNewsTasklet refine, ConvertIssueTasklet convert,
			RegisterCaseTasklet register, ExportDatasetTasklet export) {
		return new JobBuilder(TODAY_CASE, jobRepository).listener(batchLogListener)
				.start(step("collectNewsStep", collect))
				.next(step("refineNewsStep", refine))
				.next(step("convertIssueStep", convert))
				.next(step("registerCaseStep", register))
				.next(step("exportDatasetStep", export))
				.build();
	}

	// ------------------------------------------------------------------ 주간 판례집
	@Bean
	public Job weeklyReportJob(SelectWeeklyCasesTasklet select, SummarizeWeeklyTasklet summarize, RenderWeeklyPdfTasklet render,
			SaveWeeklyReportTasklet save) {
		return new JobBuilder(WEEKLY_REPORT, jobRepository).listener(batchLogListener)
				.start(step("selectWeeklyCasesStep", select))
				.next(step("summarizeWeeklyStep", summarize))
				.next(step("renderWeeklyPdfStep", render))
				.next(step("saveWeeklyReportStep", save))
				.build();
	}

	// ------------------------------------------------------------------ 국선변호인 배정
	@Bean
	public Job publicDefenderJob(AssignDefenderTasklet assign, AdvanceDebateTasklet advance) {
		return new JobBuilder(PUBLIC_DEFENDER, jobRepository).listener(batchLogListener)
				.start(step("assignDefenderStep", assign))
				.next(step("advanceDebateStep", advance))
				.build();
	}

	// ------------------------------------------------------------------ 판결 확정
	@Bean
	public Job verdictJob(FindVerdictTargetsTasklet find, JudgeCasesTasklet judge) {
		return new JobBuilder(VERDICT, jobRepository).listener(batchLogListener)
				.start(step("findVerdictTargetsStep", find))
				.next(step("judgeCasesStep", judge))
				.build();
	}

	// ------------------------------------------------------------------ 랭킹 정산
	@Bean
	public Job rankingJob(RankingTasklets ranking) {
		return new JobBuilder(RANKING, jobRepository).listener(batchLogListener)
				.start(step("eloSettleStep", ranking.elo()))
				.next(step("wilsonRecalcStep", ranking.wilson()))
				.next(step("matchRateStep", ranking.matchRate()))
				.next(step("precedentVectorStep", ranking.precedentVectors()))
				.build();
	}

	// ------------------------------------------------------------------ 법령 근거 자료 (RAG)
	@Bean
	public Job legalCorpusJob(LegalCorpusTasklets legal) {
		return new JobBuilder(LEGAL_CORPUS, jobRepository).listener(batchLogListener)
				.start(step("collectLawStep", legal.collect()))
				.next(step("describeLawStep", legal.describe()))
				.next(step("embedLawStep", legal.embed()))
				.next(step("exportLawStep", legal.export()))
				.build();
	}

	private Step step(String name, Tasklet tasklet) {
		return new StepBuilder(name, jobRepository).tasklet(tasklet, stepTx).listener(promotionListener()).build();
	}

	/** Step ExecutionContext → Job ExecutionContext (다음 Step 이 읽음) */
	private static ExecutionContextPromotionListener promotionListener() {
		ExecutionContextPromotionListener listener = new ExecutionContextPromotionListener();
		listener.setKeys(BatchKeys.PROMOTED);
		listener.setStrict(false);
		return listener;
	}
}
