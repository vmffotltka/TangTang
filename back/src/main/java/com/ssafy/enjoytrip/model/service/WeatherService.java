package com.ssafy.enjoytrip.model.service;

import java.util.Map;

import com.ssafy.enjoytrip.model.dto.WeatherDto;

public interface WeatherService {

	/** 좌표의 날짜별 예보 { 'YYYY-MM-DD': 예보 } - 오늘부터 (기상청 단기예보는 3일 뒤까지) */
	Map<String, WeatherDto.Daily> getForecast(double lat, double lng);

	/** 좌표의 현재 날씨 (기상청 초단기실황 + 초단기예보 하늘상태) */
	WeatherDto.Current getCurrent(double lat, double lng);

	/** 좌표·날짜('YYYY-MM-DD')의 일출·일몰 (한국천문연구원) */
	WeatherDto.Sun getSunTime(double lat, double lng, String date);
}
