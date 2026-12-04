package com.ssafy.enjoytrip.model.service;

import java.util.List;

/** 낙서로 코스 만들기 - 지도 위에 그린 선을 따라 들를 관광지를 골라 순서대로 */
public interface DoodleService {

	int MIN_STOPS = 3;
	int MAX_STOPS = 8;
	int MAX_PATH_POINTS = 2000;

	/** 테마: 전체(숙박 · 여행코스 빼고) · 볼거리 · 먹거리 */
	enum Theme {
		ALL, SIGHTS, FOOD;

		public static Theme of(String value) {
			if (value == null || value.isBlank()) return ALL;
			try {
				return valueOf(value.trim().toUpperCase());
			} catch (IllegalArgumentException e) {
				return ALL;
			}
		}
	}

	/**
	 * 코스에 넣은 곳
	 * @param progress 선의 처음부터 얼마나 왔는지 (0 ~ 1)
	 * @param offset   선에서 떨어진 거리 (m)
	 */
	record Stop(String contentId, String contentTypeId, String title, String addr, String image, double lat, double lng,
			double progress, int offset) {
	}

	/**
	 * @param length     그린 선 길이 (m)
	 * @param width      선 양옆으로 찾은 폭 (m)
	 * @param candidates 폭 안에서 찾은 후보 수
	 * @param stops      선을 따라가는 순서
	 */
	record Course(int length, int width, int candidates, List<Stop> stops) {
	}

	/**
	 * @param path  그린 선 [위도, 경도] (그린 순서)
	 * @param count 들를 곳 수 (3 ~ 8)
	 */
	Course makeCourse(List<double[]> path, int count, Theme theme);
}
