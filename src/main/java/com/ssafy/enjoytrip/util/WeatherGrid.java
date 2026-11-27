package com.ssafy.enjoytrip.util;

import java.time.LocalDateTime;
import java.time.ZonedDateTime;

/**
 * 기상청 격자 좌표 · 발표 시각 계산 (기상청 단기예보 활용가이드)
 * 이전에는 weather.js 가 브라우저에서 계산하던 것을 서버로 옮겼습니다.
 */
public final class WeatherGrid {

	private WeatherGrid() {
	}

	public record Grid(int nx, int ny) {
	}

	/** 위경도 → 기상청 격자 (LCC 변환식) */
	public static Grid toGrid(double lat, double lng) {
		double re = 6371.00877 / 5.0; // 지구 반경 / 격자 간격(km)
		double deg = Math.PI / 180;
		double slat1 = 30 * deg;
		double slat2 = 60 * deg;
		double olon = 126 * deg;
		double olat = 38 * deg;

		double sn = Math.tan(Math.PI * 0.25 + slat2 * 0.5) / Math.tan(Math.PI * 0.25 + slat1 * 0.5);
		sn = Math.log(Math.cos(slat1) / Math.cos(slat2)) / Math.log(sn);
		double sf = Math.tan(Math.PI * 0.25 + slat1 * 0.5);
		sf = Math.pow(sf, sn) * Math.cos(slat1) / sn;
		double ro = re * sf / Math.pow(Math.tan(Math.PI * 0.25 + olat * 0.5), sn);

		double ra = re * sf / Math.pow(Math.tan(Math.PI * 0.25 + lat * deg * 0.5), sn);
		double theta = lng * deg - olon;
		if (theta > Math.PI) theta -= 2 * Math.PI;
		if (theta < -Math.PI) theta += 2 * Math.PI;
		theta *= sn;

		return new Grid((int) Math.floor(ra * Math.sin(theta) + 43 + 0.5), (int) Math.floor(ro - ra * Math.cos(theta) + 136 + 0.5));
	}

	/** 단기예보 발표 시각: 02, 05, 08, 11, 14, 17, 20, 23시 (발표 후 약 10분 뒤부터 조회 가능) */
	public static LocalDateTime forecastBase(ZonedDateTime nowKst) {
		LocalDateTime t = nowKst.minusMinutes(10).toLocalDateTime();
		int[] hours = { 23, 20, 17, 14, 11, 8, 5, 2 };
		for (int h : hours) {
			if (h <= t.getHour()) return t.toLocalDate().atTime(h, 0);
		}
		return t.toLocalDate().minusDays(1).atTime(23, 0);
	}

	/** 초단기실황 기준 시각: 매시 정각 (40분 뒤부터 조회 가능) */
	public static LocalDateTime nowcastBase(ZonedDateTime nowKst) {
		LocalDateTime t = nowKst.minusMinutes(40).toLocalDateTime();
		return t.toLocalDate().atTime(t.getHour(), 0);
	}

	/** 초단기예보 발표 시각: 매시 30분 (45분 뒤부터 조회 가능) */
	public static LocalDateTime ultraForecastBase(ZonedDateTime nowKst) {
		LocalDateTime t = nowKst.minusMinutes(45).toLocalDateTime();
		return t.toLocalDate().atTime(t.getHour(), 30);
	}
}
