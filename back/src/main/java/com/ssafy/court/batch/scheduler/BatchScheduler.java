package com.ssafy.court.batch.scheduler;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.config.BatchJobsConfig;

import lombok.RequiredArgsConstructor;

/**
 * 자동 실행 (F905) - 사용자의 요청 없이 정해진 시간에 Job 을 실행합니다. 주기는 application.properties 의 batch.*.cron.
 * batch.schedule-enabled=false 면 스케줄 실행을 끕니다 (관리자 수동 실행만).
 */
@Component
@RequiredArgsConstructor
@ConditionalOnProperty(name = "batch.schedule-enabled", havingValue = "true", matchIfMissing = true)
public class BatchScheduler {

	private final BatchLauncher launcher;

	@Scheduled(cron = "${batch.today-case.cron}", zone = "Asia/Seoul")
	public void todayCase() {
		launcher.runScheduled(BatchJobsConfig.TODAY_CASE);
	}

	@Scheduled(cron = "${batch.weekly-report.cron}", zone = "Asia/Seoul")
	public void weeklyReport() {
		launcher.runScheduled(BatchJobsConfig.WEEKLY_REPORT);
	}

	@Scheduled(cron = "${batch.public-defender.cron}", zone = "Asia/Seoul")
	public void publicDefender() {
		launcher.runScheduled(BatchJobsConfig.PUBLIC_DEFENDER);
	}

	@Scheduled(cron = "${batch.verdict.cron}", zone = "Asia/Seoul")
	public void verdict() {
		launcher.runScheduled(BatchJobsConfig.VERDICT);
	}

	@Scheduled(cron = "${batch.ranking.cron}", zone = "Asia/Seoul")
	public void ranking() {
		launcher.runScheduled(BatchJobsConfig.RANKING);
	}

	/** 법령은 자주 바뀌지 않으므로 주 1회 다시 받아 개정된 조문만 다시 임베딩합니다. */
	@Scheduled(cron = "${batch.legal-corpus.cron}", zone = "Asia/Seoul")
	public void legalCorpus() {
		launcher.runScheduled(BatchJobsConfig.LEGAL_CORPUS);
	}
}
