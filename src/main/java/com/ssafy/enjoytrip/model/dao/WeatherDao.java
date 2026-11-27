package com.ssafy.enjoytrip.model.dao;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.WeatherDto;

/** weather_forecast / weather_nowcast / sun_time - SQL 은 resources/mappers/weather.xml */
@Mapper
public interface WeatherDao {

	/** 격자의 현재 날씨와 기준 시각 */
	record Nowcast(LocalDateTime baseTime, WeatherDto.Current current) {
	}

	/** weather_forecast 한 행 (날짜 + 예보) */
	record ForecastRow(LocalDate fcstDate, WeatherDto.Daily daily) {
	}

	/** 격자에 저장된 가장 최근 단기예보 발표 시각 (없으면 null) */
	LocalDateTime getForecastBase(@Param("nx") int nx, @Param("ny") int ny);

	/** 날짜별 예보 저장 (같은 날짜는 새 발표로 덮어씀, 지난 날짜 기록은 남김) - daily 가 비어 있으면 호출하지 않음 */
	int upsertForecast(@Param("nx") int nx, @Param("ny") int ny, @Param("baseTime") LocalDateTime baseTime,
			@Param("daily") Map<LocalDate, WeatherDto.Daily> daily);

	/** from 날짜부터 예보 (날짜순) */
	List<ForecastRow> listForecastRows(@Param("nx") int nx, @Param("ny") int ny, @Param("from") LocalDate from);

	/** from 날짜부터 예보 ('YYYY-MM-DD' → 예보, 날짜순) - 응답 JSON 모양 { daily: { 날짜: 예보 } } */
	default Map<String, WeatherDto.Daily> listForecast(int nx, int ny, LocalDate from) {
		Map<String, WeatherDto.Daily> map = new LinkedHashMap<>();
		for (ForecastRow row : listForecastRows(nx, ny, from)) map.put(row.fcstDate().toString(), row.daily());
		return map;
	}

	/** 날짜의 대표 하늘상태 (없으면 null) */
	Integer getForecastSky(@Param("nx") int nx, @Param("ny") int ny, @Param("date") LocalDate date);

	Nowcast getNowcast(@Param("nx") int nx, @Param("ny") int ny);

	int saveNowcast(@Param("nx") int nx, @Param("ny") int ny, @Param("baseTime") LocalDateTime baseTime,
			@Param("c") WeatherDto.Current current);

	/** 좌표 키(소수 둘째 자리) + 날짜의 일출·일몰 (없으면 null) */
	WeatherDto.Sun getSunTime(@Param("latKey") BigDecimal latKey, @Param("lngKey") BigDecimal lngKey, @Param("date") LocalDate date);

	int saveSunTime(@Param("latKey") BigDecimal latKey, @Param("lngKey") BigDecimal lngKey, @Param("date") LocalDate date,
			@Param("sun") WeatherDto.Sun sun);
}
