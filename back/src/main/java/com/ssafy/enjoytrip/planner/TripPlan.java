package com.ssafy.enjoytrip.planner;

import java.util.List;

/**
 * 서버가 검증한 실행 계획 (F1206).
 * steps는 항상 ATTRACTION으로 시작하고 중복 없이 실행 순서대로 정렬되어 있습니다. (관광지와 무관한 질문이면 비어 있습니다)
 * fallback이 true이면 LLM 계획을 해석하지 못해 서버 기본 계획(전체 조회)으로 대체한 것입니다.
 */
public record TripPlan(List<TripToolStep> steps, String reason, boolean fallback) {

	public TripPlan {
		steps = List.copyOf(steps);
	}

	public static TripPlan defaultPlan() {
		return new TripPlan(List.of(TripToolStep.ATTRACTION, TripToolStep.WEATHER), "계획을 해석하지 못해 관광지와 날씨를 모두 조회합니다.", true);
	}

	/**
	 * 질문이 없을 때의 기본 안내 계획. 무엇을 물을지 분석할 내용이 없으므로 LLM 계획 호출 없이
	 * 관광지와 현재 날씨를 함께 조회합니다. (LLM 왕복 1회를 줄여 응답 시간을 1~2초 단축)
	 */
	public static TripPlan forEmptyQuestion() {
		return new TripPlan(List.of(TripToolStep.ATTRACTION, TripToolStep.WEATHER), "질문이 없어 관광지 정보와 현재 날씨로 기본 안내를 합니다.", false);
	}

	/** 관광지와 무관한 질문: 조회할 단계가 없습니다. 서버는 조회와 답변 생성 없이 안내 문구만 돌려줍니다. */
	public static TripPlan offTopic(String reason) {
		return new TripPlan(List.of(), reason == null || reason.isBlank() ? "관광지 방문과 관련 없는 질문입니다." : reason, false);
	}

	public boolean isOffTopic() {
		return steps.isEmpty();
	}

	public boolean includes(TripToolStep step) {
		return steps.contains(step);
	}
}
