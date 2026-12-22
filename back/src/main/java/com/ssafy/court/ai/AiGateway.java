package com.ssafy.court.ai;

import java.util.Map;
import java.util.function.Function;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.openai.OpenAiChatOptions;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.ssafy.court.dao.LogDao;

import lombok.extern.slf4j.Slf4j;
import reactor.core.publisher.Flux;

/**
 * 모든 LLM 호출이 지나가는 관문.
 * - NF08 LLM 장애 대응: 최대 3회 재시도, 모두 실패하면 AiException (호출 쪽이 대체 응답 · 휴정 처리)
 * - NF09 호출 한도: 사건당 LLM 호출 수 상한
 * - F27 관리자 대시보드: 호출마다 llm_call_log 에 성공 여부 · 지연 시간 기록
 * - NF01 변호사 조건 동일: 같은 모델 · 같은 옵션을 options(...) 로 양측에 똑같이 적용
 */
@Slf4j
@Component
public class AiGateway {

	private final ObjectProvider<ChatClient> chatClientProvider;
	private final LogDao logDao;
	private final int maxAttempts;
	private final int maxCallsPerCase;

	public AiGateway(ObjectProvider<ChatClient> chatClientProvider, LogDao logDao,
			@Value("${court.ai.max-attempts:3}") int maxAttempts, @Value("${court.ai.max-calls-per-case:60}") int maxCallsPerCase) {
		this.chatClientProvider = chatClientProvider;
		this.logDao = logDao;
		this.maxAttempts = maxAttempts;
		this.maxCallsPerCase = maxCallsPerCase;
	}

	public boolean isAvailable() {
		return chatClientProvider.getIfAvailable() != null;
	}

	public static OpenAiChatOptions.Builder options(double temperature, Integer maxTokens) {
		OpenAiChatOptions.Builder builder = OpenAiChatOptions.builder().temperature(temperature);
		if (maxTokens != null) builder.maxTokens(maxTokens);
		return builder;
	}

	/** 모델을 따로 정한 호출 (변호사처럼 글의 질이 중요한 곳) - 비어 있으면 기본 모델 */
	public static OpenAiChatOptions.Builder options(String model, double temperature, Integer maxTokens) {
		if (isReasoningModel(model)) {
			// 추론 모델(gpt-5 · gpt-6 · o 계열)은 temperature 기본값(1)만 받고, max_tokens 대신 max_completion_tokens 를 씁니다.
			// 생각하는 토큰도 이 한도에 들어가서 넉넉히 줍니다.
			OpenAiChatOptions.Builder builder = OpenAiChatOptions.builder().model(model).temperature(1.0);
			if (maxTokens != null) builder.maxCompletionTokens(Math.max(maxTokens * 3, 4000));
			return builder;
		}
		OpenAiChatOptions.Builder builder = options(temperature, maxTokens);
		if (model != null && !model.isBlank()) builder.model(model);
		return builder;
	}

	static boolean isReasoningModel(String model) {
		return model != null && model.strip().toLowerCase().matches("(o\\d|gpt-5|gpt-6).*");
	}

	/** 동기 호출 - 재시도하고, 매 시도를 기록합니다. */
	public String call(String agent, Long caseId, Function<ChatClient, String> request) {
		ChatClient client = requireClient(caseId);
		RuntimeException last = null;
		for (int attempt = 1; attempt <= maxAttempts; attempt++) {
			long start = System.currentTimeMillis();
			try {
				String answer = request.apply(client);
				if (answer == null || answer.isBlank()) throw new AiException("AI 응답이 비어 있습니다.");
				logDao.insertLlmCall(agent, caseId, true, System.currentTimeMillis() - start, null);
				return answer.strip();
			} catch (RuntimeException e) {
				last = e;
				logDao.insertLlmCall(agent, caseId, false, System.currentTimeMillis() - start, cut(e.toString(), 300));
				log.warn("[AI] {} 호출 실패 ({}/{}): {}", agent, attempt, maxAttempts, e.toString());
			}
		}
		throw new AiException(agent + " 호출이 " + maxAttempts + "회 모두 실패했습니다.", last);
	}

	/** 스트리밍 호출 (상담 채팅, NF06) - 스트림은 중간 재시도가 어려워 시작 실패만 호출 쪽에서 대체합니다. */
	public Flux<String> stream(String agent, Long caseId, Function<ChatClient, Flux<String>> request) {
		ChatClient client = requireClient(caseId);
		long start = System.currentTimeMillis();
		return request.apply(client)
				.doOnComplete(() -> logDao.insertLlmCall(agent, caseId, true, System.currentTimeMillis() - start, null))
				.doOnError(e -> logDao.insertLlmCall(agent, caseId, false, System.currentTimeMillis() - start, cut(e.toString(), 300)));
	}

	private ChatClient requireClient(Long caseId) {
		ChatClient client = chatClientProvider.getIfAvailable();
		if (client == null) throw new AiException("AI 모델이 꺼져 있습니다. (spring.ai.model.chat=none)");
		if (caseId != null && logDao.countLlmCalls(caseId) >= maxCallsPerCase) {
			throw new AiException("사건당 LLM 호출 상한(" + maxCallsPerCase + "회)을 넘었습니다.");
		}
		return client;
	}

	public static Map<String, Object> context(long caseId, String side) {
		return Map.of("caseId", caseId, "side", side == null ? "" : side);
	}

	private static String cut(String s, int max) {
		return s == null || s.length() <= max ? s : s.substring(0, max);
	}
}
