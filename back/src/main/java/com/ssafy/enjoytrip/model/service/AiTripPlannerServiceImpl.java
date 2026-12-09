package com.ssafy.enjoytrip.model.service;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.function.Consumer;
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

import lombok.extern.slf4j.Slf4j;

/**
 * 서버 주도 실행 구조 (F1205, F1206).
 * 1) TripPlanner: LLM이 필요한 단계만 계획 (Tool 없음)
 * 2) TripPlanExecutor: 서버가 계획을 검증된 순서대로 직접 실행
 * 3) LLM: 실행 결과만 근거로 최종 응답 생성 (Tool 없음)
 */
@Slf4j
@Service
public class AiTripPlannerServiceImpl implements AiTripPlannerService {

	private static final String DEFAULT_QUESTION = "현재 날씨를 고려해 이 관광지의 방문 참고점을 알려주세요.";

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

	/** 검증 → 계획 → 서버 실행까지 마친 상태. 두 응답 방식(한 번에, 스트리밍)이 공유합니다. */
	private record Prepared(ChatClient client, String question, TripPlan plan, AiTripResourceDto resource, long started, long planned, long fetched) {
	}

	/** 관광지와 무관한 질문에 대한 안내. 근거 없이 관광지 설명으로 대신 채우지 않도록 서버가 정해진 문구로 답합니다. */
	static final String OFF_TOPIC_ANSWER = "이 질문은 관광지 정보로는 답하기 어려워요. 이 장소에 대해 궁금한 점을 물어봐 주세요. (예: \"지금 가면 춥지 않을까요?\", \"어떤 곳인가요?\")";

	@Override
	public AiTripPlanResponseDto guide(AiTripRequestDto request) {
		Prepared p = prepare(request);
		if (p.plan().isOffTopic()) return offTopic(p);
		String answer;
		try {
			answer = p.client().prompt().system(answerPrompt).user(userMessage(p.question(), p.resource())).call().content();
		} catch (RuntimeException e) {
			throw new ServiceException(502, "AI 응답을 받지 못했습니다. 잠시 후 다시 시도해주세요.", e);
		}
		return finish(p, answer);
	}

	@Override
	public AiTripPlanResponseDto guideStream(AiTripRequestDto request, Consumer<AiTripPlanResponseDto> onPrepared, Consumer<String> onDelta) {
		Prepared p = prepare(request);
		if (p.plan().isOffTopic()) {
			onPrepared.accept(new AiTripPlanResponseDto(null, view(p.plan()), null));
			return offTopic(p);
		}
		// 조회가 끝나면 계획과 조회 결과를 먼저 보내, 답변이 생성되는 동안에도 화면에 근거가 보이게 합니다.
		onPrepared.accept(new AiTripPlanResponseDto(null, view(p.plan()), p.resource()));
		StringBuilder answer = new StringBuilder();
		try {
			p.client().prompt().system(answerPrompt).user(userMessage(p.question(), p.resource())).stream().content()
					.doOnNext(delta -> {
						answer.append(delta);
						onDelta.accept(delta);
					})
					.blockLast();
		} catch (RuntimeException e) {
			throw new ServiceException(502, "AI 응답을 받지 못했습니다. 잠시 후 다시 시도해주세요.", e);
		}
		return finish(p, answer.toString());
	}

	private Prepared prepare(AiTripRequestDto request) {
		if (request == null || request.contentId() == null || !request.contentId().matches("^A?\\d{1,15}$")) {
			throw ServiceException.badRequest("관광지 번호가 올바르지 않습니다.");
		}
		boolean emptyQuestion = request.question() == null || request.question().isBlank();
		String question = emptyQuestion ? DEFAULT_QUESTION : request.question().trim();
		if (question.length() > 500) throw ServiceException.badRequest("질문은 500자 이하로 입력하세요.");
		ChatClient client = chatClientProvider.getIfAvailable();
		if (client == null) throw new ServiceException(503, "AI 안내가 아직 준비되지 않았습니다. 잠시 후 다시 이용해주세요.");

		long started = System.nanoTime();
		// 질문이 없으면 분석할 내용이 없으므로 LLM 계획 호출을 생략합니다.
		TripPlan plan = emptyQuestion ? TripPlan.forEmptyQuestion() : planner.plan(client, question);
		long planned = System.nanoTime();
		// 관광지와 무관한 질문이면 조회하지 않습니다.
		AiTripResourceDto resource = plan.isOffTopic() ? null : executor.execute(plan, request.contentId());
		return new Prepared(client, question, plan, resource, started, planned, System.nanoTime());
	}

	private AiTripPlanResponseDto offTopic(Prepared p) {
		log.info("AI 안내: 관광지와 무관한 질문이라 조회 없이 안내했습니다. (계획 {}ms)", ms(p.started(), p.planned()));
		return new AiTripPlanResponseDto(OFF_TOPIC_ANSWER, view(p.plan()), null);
	}

	private AiTripPlanResponseDto finish(Prepared p, String answer) {
		long answered = System.nanoTime();
		log.info("AI 안내 처리 시간(ms): 계획 {}, 조회 {}, 응답 {}, 전체 {} / 단계 {}", ms(p.started(), p.planned()), ms(p.planned(), p.fetched()), ms(p.fetched(), answered), ms(p.started(), answered), p.plan().steps());
		String body = answer == null ? "" : withoutSourceLines(answer);
		if (body.isBlank()) throw new ServiceException(502, "AI 응답을 받지 못했습니다. 잠시 후 다시 시도해주세요.");
		return new AiTripPlanResponseDto(body + "\n\n출처: " + sources(p.plan()), view(p.plan()), p.resource());
	}

	private static long ms(long from, long to) {
		return (to - from) / 1_000_000;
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
