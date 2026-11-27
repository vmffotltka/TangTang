package com.ssafy.enjoytrip.controller;

import java.util.Map;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.model.service.WeatherService;

import lombok.RequiredArgsConstructor;

/**
 * 날씨 (F111) · 일출/일몰 (F113) API - 서버가 공공데이터를 받아 DB 에 저장하고 정리된 JSON 으로 응답
 *   GET /api/weather/forecast?lat=&lng=            날짜별 예보 { daily: { 'YYYY-MM-DD': { min, max, sky, pty, pop } } }
 *   GET /api/weather/current?lat=&lng=             현재 날씨 { temp, humidity, wind, pty, sky }
 *   GET /api/weather/sun?lat=&lng=&date=YYYY-MM-DD 일출·일몰 { location, sunrise, sunset }
 */
@RestController
@RequestMapping("/api/weather")
@RequiredArgsConstructor
public class WeatherRestController {

	private final WeatherService weatherService;

	@GetMapping("/forecast")
	public Map<String, Map<String, WeatherDto.Daily>> forecast(@RequestParam double lat, @RequestParam double lng) {
		return Map.of("daily", weatherService.getForecast(lat, lng));
	}

	@GetMapping("/current")
	public WeatherDto.Current current(@RequestParam double lat, @RequestParam double lng) {
		return weatherService.getCurrent(lat, lng);
	}

	@GetMapping("/sun")
	public WeatherDto.Sun sun(@RequestParam double lat, @RequestParam double lng, @RequestParam(defaultValue = "") String date) {
		return weatherService.getSunTime(lat, lng, date.trim());
	}
}
