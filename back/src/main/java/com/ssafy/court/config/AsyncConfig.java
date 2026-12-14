package com.ssafy.court.config;

import java.util.concurrent.Executor;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.concurrent.ThreadPoolTaskExecutor;

/**
 * 변론 · 판결 생성은 비동기로 처리합니다 (NF07).
 * 여러 재판이 동시에 열려도 서로 밀리지 않도록 일을 나눕니다 - 변론이 몰려도 상담 답변은 따로 바로 시작합니다.
 * 스레드는 대부분 AI 응답을 기다리며 쉬므로 CPU 수보다 넉넉하게 두고, 안 쓰면 60초 뒤 정리합니다.
 */
@Configuration
public class AsyncConfig {

	/** 변론 라운드 생성 (@Async 기본) */
	@Bean(name = { "taskExecutor", "applicationTaskExecutor" })
	public Executor taskExecutor(@Value("${court.async.debate-threads:24}") int threads) {
		return pool("debate-", threads, 500);
	}

	/** AI 변호사 상담 SSE 스트리밍 */
	@Bean(name = "consultExecutor")
	public Executor consultExecutor(@Value("${court.async.consult-threads:40}") int threads) {
		return pool("consult-", threads, 200);
	}

	/** core 와 max 를 같게 둡니다 - ThreadPoolExecutor 는 대기열이 다 차야 core 위로 늘어나, 다르면 사실상 core 개만 일합니다. */
	private static Executor pool(String prefix, int threads, int queue) {
		ThreadPoolTaskExecutor executor = new ThreadPoolTaskExecutor();
		executor.setCorePoolSize(threads);
		executor.setMaxPoolSize(threads);
		executor.setQueueCapacity(queue);
		executor.setAllowCoreThreadTimeOut(true);
		executor.setThreadNamePrefix(prefix);
		executor.initialize();
		return executor;
	}
}
