package com.ssafy.enjoytrip.model.service;

import java.util.List;

/** 여행 동선 - 방문 순서대로 실제 도로를 따라가는 경로 (카카오 길찾기, 안 되면 직선) */
public interface RouteService {

	/** 한 번에 받는 최대 지점 수 (여행계획 하루치보다 넉넉하게) */
	int MAX_POINTS = 60;

	/**
	 * 지점 사이 한 구간
	 * @param distance 거리 (m) - 도로면 도로 거리, 아니면 직선거리
	 * @param duration 자동차 시간 (초). 직선 구간은 0
	 * @param road     도로를 따라간 구간이면 true, 길찾기를 못 해 직선으로 이은 구간이면 false
	 * @param path     선 좌표 [위도, 경도] (처음 · 끝은 두 지점)
	 */
	record Leg(int distance, int duration, boolean road, List<double[]> path) {
	}

	/**
	 * @param distance 전체 거리 (m)
	 * @param duration 도로 구간의 자동차 시간 합 (초)
	 * @param road     모든 구간을 도로로 찾았으면 true
	 */
	record Route(int distance, int duration, boolean road, List<Leg> legs) {
	}

	/** @param points [위도, 경도] 2 ~ MAX_POINTS 곳 (방문 순서) */
	Route getRoute(List<double[]> points);
}
