package com.ssafy.enjoytrip.model.dto;

import java.util.List;

/** Planner 방식 AI 안내 응답 - 안내문, 실제 실행한 계획, 근거로 사용한 Tool 결과입니다. */
public record AiTripPlanResponseDto(String answer, Plan plan, AiTripResourceDto resource) {

	/** fallback이 true이면 LLM 계획 대신 서버 기본 계획(관광지 + 날씨)으로 실행한 것입니다. */
	public record Plan(List<Step> steps, String reason, boolean fallback) {
	}

	/** name은 계획 단계, tool은 실행한 Tool 메서드, label은 화면 표시용 이름입니다. */
	public record Step(String name, String tool, String label) {
	}
}
