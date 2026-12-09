package com.ssafy.enjoytrip.batch.scheduler;

import java.time.LocalDate;
import java.time.ZoneId;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.batch.tasklet.NewsReportJobParams;
import com.ssafy.enjoytrip.exception.ServiceException;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 자동 실행 (F905) - 사용자 요청 없이 batch.news-report.cron 주기(기본 매일 07:00, 서울 시간)에 Job 을 실행합니다.
 * batch.news-report.schedule-enabled=false 면 등록하지 않습니다. (관리자 API 로는 계속 실행 가능)
 */
@Slf4j
@Component
@RequiredArgsConstructor
@ConditionalOnProperty(name = "batch.news-report.schedule-enabled", havingValue = "true", matchIfMissing = true)
public class NewsReportScheduler {

	private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

	private final NewsReportLauncher launcher;

	@Scheduled(cron = "${batch.news-report.cron:0 0 7 * * *}", zone = "Asia/Seoul")
	public void runDaily() {
		try {
			NewsReportLauncher.LaunchResult result = launcher.launch(LocalDate.now(SEOUL), NewsReportJobParams.SCHEDULE);
			log.info("[뉴스 리포트] 스케줄 실행 결과: {}", result);
		} catch (ServiceException e) {
			// 관리자가 수동으로 돌리는 중이면 이번 주기는 건너뜀 - 예외를 밖으로 던지면 스케줄러 스레드 로그만 지저분해짐
			log.warn("[뉴스 리포트] 스케줄 실행을 건너뜁니다: {}", e.getMessage());
		}
	}
}
