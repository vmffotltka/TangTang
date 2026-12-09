package com.ssafy.enjoytrip.model.dto;

/**
 * 날씨 (F111) · 일출/일몰 (F113) 응답 - weather.js 가 쓰던 모양 그대로
 */
public final class WeatherDto {

	private WeatherDto() {
	}

	/** 하루 예보 { min, max, sky, pty, pop } (weather_forecast 한 행) */
	public record Daily(Double min, Double max, Integer sky, int pty, int pop) {
	}

	/** 현재 날씨 { temp, humidity, wind, pty, sky } (weather_nowcast) */
	public record Current(Double temp, Double humidity, Double wind, int pty, Integer sky) {
	}

	/** 일출·일몰 { location, sunrise: '06:49', sunset: '17:25' } (sun_time) */
	public record Sun(String location, String sunrise, String sunset) {
	}
}
