package com.ssafy.enjoytrip.controller;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AiTripPlanResponseDto;
import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;
import com.ssafy.enjoytrip.model.dto.AiTripResponseDto;
import com.ssafy.enjoytrip.model.service.AiTripPlannerService;
import com.ssafy.enjoytrip.model.service.AiTripService;

import jakarta.annotation.PreDestroy;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

@Slf4j
@RestController
@RequestMapping("/api/ai/trips")
@RequiredArgsConstructor
public class AiTripRestController {

	private static final long STREAM_TIMEOUT_MS = 120_000;

	private final AiTripService aiTripService;
	private final AiTripPlannerService aiTripPlannerService;
	/** 스트리밍 응답은 LLM을 기다리는 동안 요청 스레드를 붙잡지 않도록 가상 스레드에서 처리합니다. */
	private final ExecutorService streamExecutor = Executors.newVirtualThreadPerTaskExecutor();

	/** LLM 주도 방식: LLM이 Tool을 직접 호출하고 서버는 호출을 검증합니다. */
	@PostMapping
	public AiTripResponseDto guide(@RequestBody AiTripRequestDto request) {
		return aiTripService.guide(request);
	}

	/** Planner 방식 (F1206): LLM은 계획만 세우고, 서버가 Tool을 실행한 뒤 LLM이 최종 응답을 생성합니다. */
	@PostMapping("/planned")
	public AiTripPlanResponseDto guideWithPlanner(@RequestBody AiTripRequestDto request) {
		return aiTripPlannerService.guide(request);
	}

	/**
	 * Planner 방식의 스트리밍 응답 (Server-Sent Events). 화면에서 사용합니다.
	 * plan(계획과 조회 결과) → delta(답변 조각, 여러 번) → done(출처까지 정리한 최종 결과) 순서로 보내고,
	 * 실패하면 error(status, message)를 보냅니다.
	 */
	@PostMapping(value = "/planned/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
	public SseEmitter guideWithPlannerStream(@RequestBody AiTripRequestDto request) {
		SseEmitter emitter = new SseEmitter(STREAM_TIMEOUT_MS);
		streamExecutor.execute(() -> {
			try {
				AiTripPlanResponseDto result = aiTripPlannerService.guideStream(request,
						prepared -> send(emitter, "plan", prepared),
						delta -> send(emitter, "delta", Map.of("text", delta)));
				send(emitter, "done", result);
			} catch (ServiceException e) {
				trySend(emitter, "error", Map.of("status", e.getStatus(), "message", e.getMessage()));
			} catch (UncheckedIOException e) {
				log.debug("AI 안내 스트림 연결이 끊겼습니다: {}", e.getMessage());
			} catch (RuntimeException e) {
				log.warn("AI 안내 스트림 처리 실패", e);
				trySend(emitter, "error", Map.of("status", 500, "message", "AI 안내 중 오류가 발생했습니다. 잠시 후 다시 시도해주세요."));
			} finally {
				emitter.complete();
			}
		});
		return emitter;
	}

	private static void send(SseEmitter emitter, String name, Object data) {
		try {
			emitter.send(SseEmitter.event().name(name).data(data, MediaType.APPLICATION_JSON));
		} catch (IOException e) {
			// 사용자가 창을 닫았으면 남은 답변 생성을 멈추도록 예외로 알립니다.
			throw new UncheckedIOException(e);
		}
	}

	private static void trySend(SseEmitter emitter, String name, Object data) {
		try {
			send(emitter, name, data);
		} catch (UncheckedIOException ignored) {
			// 연결이 이미 끊겼으면 보낼 곳이 없습니다.
		}
	}

	@PreDestroy
	void shutdown() {
		streamExecutor.shutdown();
	}
}
