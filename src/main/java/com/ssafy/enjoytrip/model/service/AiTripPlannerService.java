package com.ssafy.enjoytrip.model.service;

import com.ssafy.enjoytrip.model.dto.AiTripPlanResponseDto;
import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;

/** Planner가 계획하고 서버가 Tool을 실행한 뒤, LLM은 최종 응답만 생성하는 AI 안내 (F1206). */
public interface AiTripPlannerService {

	AiTripPlanResponseDto guide(AiTripRequestDto request);
}
