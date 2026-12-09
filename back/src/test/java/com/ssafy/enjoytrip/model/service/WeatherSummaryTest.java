package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.util.JsonUtil;

/** 기상청 단기예보 → 일별 요약 (weather_forecast 에 저장되는 값) */
class WeatherSummaryTest {

	private final List<JsonNode> items = new ArrayList<>();

	private void item(String date, String time, String category, String value) {
		ObjectNode node = JsonUtil.MAPPER.createObjectNode();
		node.put("fcstDate", date);
		node.put("fcstTime", time);
		node.put("category", category);
		node.put("fcstValue", value);
		items.add(node);
	}

	@Test
	void usesTmnTmxAndNoonSky() {
		item("20261106", "0900", "TMP", "10");
		item("20261106", "0600", "TMN", "4.0");
		item("20261106", "1500", "TMX", "17.0");
		item("20261106", "1100", "SKY", "1");
		item("20261106", "1300", "SKY", "4");
		item("20261106", "1300", "POP", "20");
		item("20261106", "1500", "POP", "30");

		WeatherDto.Daily day = WeatherServiceImpl.summarizeForecast(items).get(LocalDate.of(2026, 11, 6));
		assertEquals(4.0, day.min());
		assertEquals(17.0, day.max());
		assertEquals(1, day.sky()); // 11시와 13시가 정오에서 같은 거리 → 앞 시각
		assertEquals(0, day.pty());
		assertEquals(30, day.pop());
	}

	@Test
	void daytimeRainWinsOverNoonSky() {
		item("20261106", "1200", "SKY", "1");
		item("20261106", "1200", "PTY", "0");
		item("20261106", "1600", "SKY", "4");
		item("20261106", "1600", "PTY", "4");
		item("20261106", "2100", "PTY", "1"); // 밤비는 대표 날씨에 쓰지 않음

		WeatherDto.Daily day = WeatherServiceImpl.summarizeForecast(items).get(LocalDate.of(2026, 11, 6));
		assertEquals(4, day.sky());
		assertEquals(4, day.pty());
	}

	@Test
	void fallsBackToTmpWhenTmnTmxPassed_andDropsTrailingPartialDay() {
		item("20261106", "1800", "TMP", "12");
		item("20261106", "2100", "TMP", "9");
		item("20261107", "0000", "TMP", "7"); // 예보 범위 끝에 섞여 온 다음 날 0시 (최저/최고 없음)

		Map<LocalDate, WeatherDto.Daily> daily = WeatherServiceImpl.summarizeForecast(items);
		WeatherDto.Daily today = daily.get(LocalDate.of(2026, 11, 6));
		assertEquals(9.0, today.min());
		assertEquals(12.0, today.max());
		assertNull(today.sky());
		assertFalse(daily.containsKey(LocalDate.of(2026, 11, 7)));
	}
}
