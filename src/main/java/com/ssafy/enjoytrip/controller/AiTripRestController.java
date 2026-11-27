package com.ssafy.enjoytrip.controller;

import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.model.dto.AiTripPlanResponseDto;
import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;
import com.ssafy.enjoytrip.model.dto.AiTripResponseDto;
import com.ssafy.enjoytrip.model.service.AiTripPlannerService;
import com.ssafy.enjoytrip.model.service.AiTripService;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/ai/trips")
@RequiredArgsConstructor
public class AiTripRestController {

	private final AiTripService aiTripService;
	private final AiTripPlannerService aiTripPlannerService;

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
}
