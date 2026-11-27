package com.ssafy.enjoytrip.planner;

import java.util.List;

/**
 * 서버가 검증한 실행 계획 (F1206).
 * steps는 항상 ATTRACTION으로 시작하고 중복 없이 실행 순서대로 정렬되어 있습니다.
 * fallback이 true이면 LLM 계획을 해석하지 못해 서버 기본 계획(전체 조회)으로 대체한 것입니다.
 */
public record TripPlan(List<TripToolStep> steps, String reason, boolean fallback) {

	public TripPlan {
		steps = List.copyOf(steps);
	}

	public static TripPlan defaultPlan() {
		return new TripPlan(List.of(TripToolStep.ATTRACTION, TripToolStep.WEATHER), "계획을 해석하지 못해 관광지와 날씨를 모두 조회합니다.", true);
	}

	public boolean includes(TripToolStep step) {
		return steps.contains(step);
	}
}
