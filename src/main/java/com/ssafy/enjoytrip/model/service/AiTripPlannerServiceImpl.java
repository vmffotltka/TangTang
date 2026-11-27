package com.ssafy.enjoytrip.model.service;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.stream.Collectors;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AiTripPlanResponseDto;
import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;
import com.ssafy.enjoytrip.model.dto.AiTripResourceDto;
import com.ssafy.enjoytrip.planner.TripPlan;
import com.ssafy.enjoytrip.planner.TripPlanExecutor;
import com.ssafy.enjoytrip.planner.TripPlanner;
import com.ssafy.enjoytrip.planner.TripToolStep;
import com.ssafy.enjoytrip.util.JsonUtil;

/**
 * 서버 주도 실행 구조 (F1205, F1206).
 * 1) TripPlanner: LLM이 필요한 단계만 계획 (Tool 없음)
 * 2) TripPlanExecutor: 서버가 계획을 검증된 순서대로 직접 실행
 * 3) LLM: 실행 결과만 근거로 최종 응답 생성 (Tool 없음)
 */
@Service
public class AiTripPlannerServiceImpl implements AiTripPlannerService {

	private static final String DEFAULT_QUESTION = "이 관광지의 방문 참고점을 알려주세요.";

	private final ObjectProvider<ChatClient> chatClientProvider;
	private final TripPlanner planner;
	private final TripPlanExecutor executor;
	private final String answerPrompt;

	public AiTripPlannerServiceImpl(ObjectProvider<ChatClient> chatClientProvider, TripPlanner planner, TripPlanExecutor executor,
			@Value("classpath:prompts/trip-answer.txt") Resource answerPrompt) throws IOException {
		this.chatClientProvider = chatClientProvider;
		this.planner = planner;
		this.executor = executor;
		this.answerPrompt = answerPrompt.getContentAsString(StandardCharsets.UTF_8);
	}

	@Override
	public AiTripPlanResponseDto guide(AiTripRequestDto request) {
		if (request == null || request.contentId() == null || !request.contentId().matches("^A?\\d{1,15}$")) {
			throw ServiceException.badRequest("관광지 번호가 올바르지 않습니다.");
		}
		String question = request.question() == null || request.question().isBlank() ? DEFAULT_QUESTION : request.question().trim();
		if (question.length() > 500) throw ServiceException.badRequest("질문은 500자 이하로 입력하세요.");
		ChatClient client = chatClientProvider.getIfAvailable();
		if (client == null) throw new ServiceException(503, "AI 안내가 아직 준비되지 않았습니다. 잠시 후 다시 이용해주세요.");

		TripPlan plan = planner.plan(client, question);
		AiTripResourceDto resource = executor.execute(plan, request.contentId());

		String answer;
		try {
			answer = client.prompt().system(answerPrompt).user(userMessage(question, resource)).call().content();
		} catch (RuntimeException e) {
			throw new ServiceException(502, "AI 응답을 받지 못했습니다. 잠시 후 다시 시도해주세요.", e);
		}
		String body = answer == null ? "" : withoutSourceLines(answer);
		if (body.isBlank()) throw new ServiceException(502, "AI 응답을 받지 못했습니다. 잠시 후 다시 시도해주세요.");
		return new AiTripPlanResponseDto(body + "\n\n출처: " + sources(plan), view(plan), resource);
	}

	/** 출처는 실제 실행한 단계로 서버가 붙이므로, 모델이 임의로 쓴 출처 문장은 지웁니다. */
	private static String withoutSourceLines(String answer) {
		return answer.lines().filter(line -> !line.strip().startsWith("출처")).collect(Collectors.joining("\n")).strip();
	}

	private static String userMessage(String question, AiTripResourceDto resource) {
		try {
			return "[사용자 질문]\n" + question + "\n\n[조회 결과]\n" + JsonUtil.MAPPER.writeValueAsString(resource);
		} catch (JsonProcessingException e) {
			throw new ServiceException(502, "조회 결과를 정리하지 못했습니다. 다시 시도해주세요.", e);
		}
	}

	/** 실제로 실행한 단계만 출처로 표시합니다. */
	private static String sources(TripPlan plan) {
		return plan.includes(TripToolStep.WEATHER) ? "한국관광공사 TourAPI · 기상청" : "한국관광공사 TourAPI";
	}

	private static AiTripPlanResponseDto.Plan view(TripPlan plan) {
		var steps = plan.steps().stream().map(s -> new AiTripPlanResponseDto.Step(s.name(), s.toolName(), s.label())).toList();
		return new AiTripPlanResponseDto.Plan(steps, plan.reason(), plan.fallback());
	}
}
