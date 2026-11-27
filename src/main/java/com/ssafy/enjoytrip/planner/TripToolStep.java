package com.ssafy.enjoytrip.planner;

import java.util.Locale;
import java.util.Optional;

/**
 * Planner가 고를 수 있는 Tool 실행 단계 (F1206).
 * 선언 순서가 곧 실행 순서입니다. WEATHER는 ATTRACTION 결과의 좌표가 필요하므로 뒤에 둡니다.
 */
public enum TripToolStep {

	ATTRACTION("getAttraction", "관광지 정보 조회"),
	WEATHER("getCurrentWeather", "현재 날씨 조회");

	private final String toolName;
	private final String label;

	TripToolStep(String toolName, String label) {
		this.toolName = toolName;
		this.label = label;
	}

	public String toolName() {
		return toolName;
	}

	public String label() {
		return label;
	}

	/** LLM이 돌려준 단계 이름을 해석합니다. 목록에 없는 이름은 무시합니다. */
	public static Optional<TripToolStep> from(String name) {
		if (name == null) return Optional.empty();
		String key = name.trim().toUpperCase(Locale.ROOT);
		for (TripToolStep step : values()) {
			if (step.name().equals(key)) return Optional.of(step);
		}
		return Optional.empty();
	}
}
