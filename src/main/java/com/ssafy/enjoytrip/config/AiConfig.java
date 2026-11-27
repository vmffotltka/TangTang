package com.ssafy.enjoytrip.config;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Spring AI 연결 (F1202) - 키가 준비된 환경에서만 ChatClient를 등록합니다.
 * 기본 호출은 요청의 tools(...)로 등록합니다. Planner가 실행한 결과로 최종 응답을 만들 때는 Tool을 등록하지 않습니다.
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
