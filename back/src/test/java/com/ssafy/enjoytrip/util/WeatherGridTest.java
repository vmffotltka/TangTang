package com.ssafy.enjoytrip.util;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;

import org.junit.jupiter.api.Test;

class WeatherGridTest {

	private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

	private static ZonedDateTime kst(int day, int hour, int minute) {
		return ZonedDateTime.of(2026, 11, day, hour, minute, 0, 0, SEOUL);
	}

	@Test
	void toGrid_matchesKmaGuideExamples() {
		// 기상청 활용가이드 격자표: 서울 중구 (60, 127), 부산 중구 (97, 74), 제주시 (53, 38)
		assertEquals(new WeatherGrid.Grid(60, 127), WeatherGrid.toGrid(37.5635, 126.9975));
		assertEquals(new WeatherGrid.Grid(97, 74), WeatherGrid.toGrid(35.1032, 129.0345));
		assertEquals(new WeatherGrid.Grid(53, 38), WeatherGrid.toGrid(33.4996, 126.5312));
	}

	@Test
	void forecastBase_usesLatestAnnouncementAfterTenMinutes() {
		assertEquals(LocalDateTime.of(2026, 11, 6, 2, 0), WeatherGrid.forecastBase(kst(6, 2, 10)));
		assertEquals(LocalDateTime.of(2026, 11, 5, 23, 0), WeatherGrid.forecastBase(kst(6, 2, 9)));
		assertEquals(LocalDateTime.of(2026, 11, 6, 11, 0), WeatherGrid.forecastBase(kst(6, 13, 59)));
		assertEquals(LocalDateTime.of(2026, 11, 6, 23, 0), WeatherGrid.forecastBase(kst(6, 23, 30)));
	}

	@Test
	void nowcastAndUltraForecastBase() {
		assertEquals(LocalDateTime.of(2026, 11, 6, 10, 0), WeatherGrid.nowcastBase(kst(6, 10, 40)));
		assertEquals(LocalDateTime.of(2026, 11, 6, 9, 0), WeatherGrid.nowcastBase(kst(6, 10, 39)));
		assertEquals(LocalDateTime.of(2026, 11, 5, 23, 0), WeatherGrid.nowcastBase(kst(6, 0, 20)));
		assertEquals(LocalDateTime.of(2026, 11, 6, 10, 30), WeatherGrid.ultraForecastBase(kst(6, 11, 15)));
		assertEquals(LocalDateTime.of(2026, 11, 6, 9, 30), WeatherGrid.ultraForecastBase(kst(6, 10, 44)));
	}
}
