package com.ssafy.enjoytrip.config;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Spring AI 연결 (F1202) - 키가 준비된 환경에서만 ChatClient를 등록합니다.
 * Tool은 전역으로 등록하지 않고, AiTripServiceImpl이 요청마다 toolCallbacks(...)로 등록합니다.
 * Spring AI 2.0.3이 ToolCallingAdvisor를 자동 등록하므로 여기서 중복 추가하지 않습니다.
 */
@Configuration
@ConditionalOnProperty(name = "spring.ai.model.chat", havingValue = "openai")
public class AiConfig {

	@Bean
	public ChatClient chatClient(ChatClient.Builder builder) {
		return builder.build();
	}
}
