package com.ssafy.enjoytrip.batch.ai;

import java.io.IOException;
import java.nio.charset.StandardCharsets;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.openai.OpenAiChatModel.ResponseFormat;
import org.springframework.ai.openai.OpenAiChatOptions;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.util.JsonUtil;

/**
 * 생성형 AI 호출 (F903) - Spring AI ChatClient(OpenAI 호환, 수업 GMS)에 기사 JSON 을 주고 JSON Schema 형식의 요약을 받습니다.
 * 모델이 꺼져 있거나(spring.ai.model.chat=none) 호출·파싱에 실패하면 예외를 던지고, 재시도와 대체는 NewsSummarizer 가 맡습니다.
 */
@Component
public class NewsSummaryAiClient {

	/** AI 를 쓸 수 없을 때 (모델 꺼짐, 네트워크 오류, 형식이 맞지 않는 응답) */
	public static class AiCallException extends RuntimeException {
		private static final long serialVersionUID = 1L;

		public AiCallException(String message) {
			super(message);
		}

		public AiCallException(String message, Throwable cause) {
			super(message, cause);
		}
	}

	private static final int MAX_ANSWER_LENGTH = 20_000;

	private final ObjectProvider<ChatClient> chatClientProvider;
	private final String systemPrompt;

	public NewsSummaryAiClient(ObjectProvider<ChatClient> chatClientProvider,
			@Value("classpath:prompts/news-report-system.txt") Resource systemPrompt) throws IOException {
		this.chatClientProvider = chatClientProvider;
		this.systemPrompt = systemPrompt.getContentAsString(StandardCharsets.UTF_8);
	}

	public boolean isAvailable() {
		return chatClientProvider.getIfAvailable() != null;
	}

	/** context 를 JSON 으로 보내고, schema 에 맞춘 JSON 응답을 돌려줍니다. */
	public JsonNode call(Object context, Object schema) {
		ChatClient client = chatClientProvider.getIfAvailable();
		if (client == null) {
			throw new AiCallException("AI 모델이 꺼져 있습니다. (spring.ai.model.chat=none)");
		}
		String answer;
		try {
			ResponseFormat format = ResponseFormat.builder().type(ResponseFormat.Type.JSON_SCHEMA)
					.jsonSchema(JsonUtil.MAPPER.writeValueAsString(schema)).strict(true).build();
			answer = client.prompt().system(systemPrompt)
					.user("오늘의 여행 기사(JSON):\n" + JsonUtil.MAPPER.writeValueAsString(context))
					.options(OpenAiChatOptions.builder().responseFormat(format)).call().content();
		} catch (IOException e) {
			throw new AiCallException("AI 요청을 만들지 못했습니다.", e);
		} catch (RuntimeException e) {
			throw new AiCallException("AI 호출 실패: " + e.getClass().getSimpleName(), e);
		}
		if (answer == null || answer.isBlank()) throw new AiCallException("AI 응답이 비어 있습니다.");
		if (answer.length() > MAX_ANSWER_LENGTH) throw new AiCallException("AI 응답이 너무 깁니다.");
		String json = answer.strip();
		if (json.startsWith("```")) json = json.replaceFirst("^```(?:json)?\\s*", "").replaceFirst("\\s*```$", "");
		try {
			return JsonUtil.parse(json);
		} catch (IOException e) {
			throw new AiCallException("AI 응답이 JSON 형식이 아닙니다.", e);
		}
	}
}
