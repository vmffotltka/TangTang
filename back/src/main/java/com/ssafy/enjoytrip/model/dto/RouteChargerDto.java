package com.ssafy.enjoytrip.model.dto;

/**
 * 여행계획 여행지 주변 충전소 (F114 - 관광경로상의 전기차 충전소)
 * seq: 여행지 순서, distance: 여행지에서 충전소까지 직선거리(m)
 */
public record RouteChargerDto(int seq, String placeTitle, String statId, String statNm, String addr,
		double lat, double lng, String busiNm, int distance, int total, int available, Integer maxOutput) {
}
