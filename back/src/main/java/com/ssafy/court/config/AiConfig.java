package com.ssafy.court.config;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Spring AI 연결 (F1202) - 키가 준비된 환경(spring.ai.model.chat=openai)에서만 ChatClient 를 등록합니다.
 * 모델 벤더 · 주소 · 모델명은 설정만 바꿔 교체하고, 에이전트 코드는 ChatClient 만 압니다.
 * Tool 은 전역 등록하지 않고 에이전트가 자기 역할의 Tool 만 요청마다 넘깁니다.
 */
@Configuration
@ConditionalOnProperty(name = "spring.ai.model.chat", havingValue = "openai")
public class AiConfig {

	@Bean
	public ChatClient chatClient(ChatClient.Builder builder) {
		return builder.build();
	}
}
