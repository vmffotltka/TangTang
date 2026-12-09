package com.ssafy.enjoytrip.planner;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.EnumSet;
import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

/**
 * 사용자 질문을 분석해 필요한 Tool 단계와 순서를 정합니다 (F1206).
 * LLM에는 Tool을 주지 않고 계획(JSON)만 받습니다. 실제 실행은 {@link TripPlanExecutor}가 합니다.
 * LLM 계획은 그대로 믿지 않고, 허용된 단계만 남기고 의존 순서에 맞춰 다시 정렬합니다.
 */
@Component
public class TripPlanner {

	private static final Logger log = LoggerFactory.getLogger(TripPlanner.class);
	private static final int MAX_REASON_LENGTH = 200;

	private final String systemPrompt;

	public TripPlanner(@Value("classpath:prompts/trip-planner.txt") Resource systemPrompt) throws IOException {
		this.systemPrompt = systemPrompt.getContentAsString(StandardCharsets.UTF_8);
	}

	public TripPlan plan(ChatClient client, String question) {
		Draft draft;
		try {
			draft = client.prompt().system(systemPrompt).user(question).call().entity(Draft.class);
		} catch (RuntimeException e) {
			log.warn("Planner 응답을 해석하지 못해 기본 계획으로 진행합니다: {}", e.getMessage());
			return TripPlan.defaultPlan();
		}
		return normalize(draft);
	}

	/** 허용 목록 밖의 단계는 버리고, 기본 자료인 ATTRACTION은 항상 포함하며, 의존 순서(enum 선언 순서)로 정렬합니다. */
	static TripPlan normalize(Draft draft) {
		if (draft == null || draft.steps() == null) return TripPlan.defaultPlan();
		String reason = draft.reason() == null ? "" : draft.reason().strip();
		if (reason.length() > MAX_REASON_LENGTH) reason = reason.substring(0, MAX_REASON_LENGTH);
		// 관광지와 무관하다고 명시한 경우에만 조회 없이 안내합니다. (값이 없으면 관련 있는 질문으로 봅니다)
		if (Boolean.FALSE.equals(draft.relevant())) return TripPlan.offTopic(reason);
		EnumSet<TripToolStep> steps = EnumSet.of(TripToolStep.ATTRACTION);
		for (String name : draft.steps()) TripToolStep.from(name).ifPresent(steps::add);
		return new TripPlan(List.copyOf(steps), reason, false);
	}

	/** LLM이 돌려주는 계획 초안 (Spring AI 구조화 출력으로 변환). relevant: 질문이 이 관광지 방문과 관련 있는지 */
	record Draft(List<String> steps, String reason, Boolean relevant) {
	}
}
