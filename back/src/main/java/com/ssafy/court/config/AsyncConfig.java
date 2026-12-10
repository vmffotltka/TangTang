package com.ssafy.court.config;

import java.util.concurrent.Executor;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.concurrent.ThreadPoolTaskExecutor;

/** 변론 · 판결 생성은 비동기로 처리합니다 (NF07). SSE 상담 스트리밍도 이 풀을 씁니다. */
@Configuration
public class AsyncConfig {

	@Bean(name = { "taskExecutor", "applicationTaskExecutor" })
	public Executor taskExecutor() {
		ThreadPoolTaskExecutor executor = new ThreadPoolTaskExecutor();
		executor.setCorePoolSize(4);
		executor.setMaxPoolSize(8);
		executor.setQueueCapacity(100);
		executor.setThreadNamePrefix("court-");
		executor.initialize();
		return executor;
	}
}
