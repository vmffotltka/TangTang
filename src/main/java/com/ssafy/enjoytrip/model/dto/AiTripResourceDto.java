package com.ssafy.enjoytrip.model.dto;

/** 관광지·날씨 Tool 실행 결과 (F1201 Resource) - Prompt와 최종 응답에서 함께 사용합니다. */
public record AiTripResourceDto(Attraction attraction, WeatherDto.Current weather) {

	public record Attraction(String contentId, String title, String addr, double lat, double lng, String overview) {
	}
}
