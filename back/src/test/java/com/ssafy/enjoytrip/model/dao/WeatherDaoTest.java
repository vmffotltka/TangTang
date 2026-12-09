package com.ssafy.enjoytrip.model.dao;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dto.WeatherDto;

/** WeatherDao - record 생성자 매핑, Map foreach upsert, NULL 값 (테스트마다 롤백) */
@SpringBootTest
@Transactional
class WeatherDaoTest {

	// 실제 격자와 겹치지 않는 좌표 (기상청 격자는 149 x 253 까지)
	private static final int NX = 1;
	private static final int NY = 1;

	@Autowired
	WeatherDao weatherDao;

	@Test
	@DisplayName("upsertForecast: 같은 날짜는 새 발표로 덮어씀, 비어 있는 기온·하늘상태는 NULL 그대로")
	void forecast() {
		LocalDate today = LocalDate.of(2030, 1, 1);
		LocalDateTime base1 = today.atTime(5, 0);
		Map<LocalDate, WeatherDto.Daily> first = new LinkedHashMap<>();
		first.put(today, new WeatherDto.Daily(-3.0, 4.5, 1, 0, 10));
		first.put(today.plusDays(1), new WeatherDto.Daily(null, 6.0, null, 1, 60));
		assertEquals(2, weatherDao.upsertForecast(NX, NY, base1, first));
		assertEquals(base1, weatherDao.getForecastBase(NX, NY));

		Map<String, WeatherDto.Daily> saved = weatherDao.listForecast(NX, NY, today);
		assertEquals(List.of("2030-01-01", "2030-01-02"), List.copyOf(saved.keySet()));
		assertEquals(new WeatherDto.Daily(-3.0, 4.5, 1, 0, 10), saved.get("2030-01-01"));
		assertEquals(new WeatherDto.Daily(null, 6.0, null, 1, 60), saved.get("2030-01-02"));

		// 다음 발표: 둘째 날만 바뀜
		weatherDao.upsertForecast(NX, NY, base1.plusHours(3), Map.of(today.plusDays(1), new WeatherDto.Daily(1.0, 7.0, 4, 0, 30)));
		assertEquals(new WeatherDto.Daily(1.0, 7.0, 4, 0, 30), weatherDao.listForecast(NX, NY, today).get("2030-01-02"));
		assertEquals(1, weatherDao.listForecast(NX, NY, today.plusDays(1)).size());
		assertEquals(4, weatherDao.getForecastSky(NX, NY, today.plusDays(1)));
		assertNull(weatherDao.getForecastSky(NX, NY, today.plusDays(5)));
	}

	@Test
	@DisplayName("saveNowcast / getNowcast: 습도는 정수로 반올림, 하늘상태 없음(NULL)")
	void nowcast() {
		assertNull(weatherDao.getNowcast(NX, NY));
		LocalDateTime base = LocalDateTime.of(2030, 1, 1, 9, 0);
		weatherDao.saveNowcast(NX, NY, base, new WeatherDto.Current(2.5, 55.6, 3.2, 0, null));

		WeatherDao.Nowcast saved = weatherDao.getNowcast(NX, NY);
		assertEquals(base, saved.baseTime());
		assertEquals(new WeatherDto.Current(2.5, 56.0, 3.2, 0, null), saved.current());
	}

	@Test
	@DisplayName("saveSunTime / getSunTime: 'HH:mm' ↔ TIME, 값이 없으면 '-' ↔ NULL")
	void sunTime() {
		BigDecimal lat = new BigDecimal("37.57");
		BigDecimal lng = new BigDecimal("126.98");
		LocalDate date = LocalDate.of(2030, 6, 21);
		assertNull(weatherDao.getSunTime(lat, lng, date));

		weatherDao.saveSunTime(lat, lng, date, new WeatherDto.Sun("서울", "05:11", "-"));
		assertEquals(new WeatherDto.Sun("서울", "05:11", "-"), weatherDao.getSunTime(lat, lng, date));
	}
}
