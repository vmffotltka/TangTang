package com.ssafy.enjoytrip.model.service;

import java.util.function.Consumer;

import com.ssafy.enjoytrip.model.dto.AiTripPlanResponseDto;
import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;

/** Planner가 계획하고 서버가 Tool을 실행한 뒤, LLM은 최종 응답만 생성하는 AI 안내 (F1206). */
public interface AiTripPlannerService {

	AiTripPlanResponseDto guide(AiTripRequestDto request);

	/**
	 * guide와 같은 흐름이지만 최종 응답을 스트리밍합니다.
	 * 조회가 끝나면 onPrepared(answer는 null)를, 답변 조각마다 onDelta를 호출하고, 출처까지 정리한 최종 결과를 반환합니다.
	 */
	AiTripPlanResponseDto guideStream(AiTripRequestDto request, Consumer<AiTripPlanResponseDto> onPrepared, Consumer<String> onDelta);
}
