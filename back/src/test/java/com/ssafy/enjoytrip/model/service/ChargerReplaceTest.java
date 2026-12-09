package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dao.ChargerDao;
import com.ssafy.enjoytrip.model.dao.PlanDao;
import com.ssafy.enjoytrip.model.dto.ChargerStationDto;
import com.ssafy.enjoytrip.model.dto.PlanPlaceDto;
import com.ssafy.enjoytrip.model.dto.RouteChargerDto;

/**
 * 구군 충전소 교체 (ChargerServiceImpl.replaceStations → ChargerDao 여러 매퍼) - 외부 API 없이 저장 · 조회만, 테스트마다 롤백
 * 부산 해운대구(26.350) · 수영구(26.500) 를 쓰고, 끝나면 원래 데이터로 돌아갑니다.
 */
@SpringBootTest
@Transactional
class ChargerReplaceTest {

	@Autowired
	ChargerServiceImpl chargerService;

	@Autowired
	ChargerDao chargerDao;

	@Autowired
	PlanDao planDao;

	private static ChargerStationDto station(String statId, double lat, double lng, ChargerStationDto.Charger... chargers) {
		ChargerStationDto s = new ChargerStationDto();
		s.setStatId(statId);
		s.setStatNm("테스트 충전소 " + statId);
		s.setAddr("주소");
		s.setLat(lat);
		s.setLng(lng);
		s.setBusiNm("테스트");
		s.getChargers().addAll(List.of(chargers));
		return s;
	}

	private static ChargerStationDto.Charger charger(String id, String type, String stat, String output, String updated) {
		return new ChargerStationDto.Charger(id, type, "", stat, "", output, updated);
	}

	@Test
	@DisplayName("교체 후 조회: 충전소 1 : 충전기 N 묶음, 출력 · 갱신 시각 변환, 코드표에 없는 타입은 '기타'로 등록")
	void replaceAndList() {
		chargerService.replaceStations("26", "350", List.of(
				station("TEST0001", 35.16, 129.16,
						charger("01", "98", "2", "100", "20261106090022"),
						charger("02", "01", "3", "", "bad"))));

		List<ChargerStationDto> list = chargerDao.listStations("26", "350");
		assertEquals(1, list.size());
		ChargerStationDto s = list.getFirst();
		assertEquals(2, s.getTotal());
		assertEquals(1, s.getAvailable());
		ChargerStationDto.Charger c1 = s.getChargers().getFirst();
		assertEquals("기타", c1.typeName());
		assertEquals("100", c1.output());
		assertEquals("2026-11-06 09:00", c1.statUpdDt());
		ChargerStationDto.Charger c2 = s.getChargers().get(1);
		assertEquals("", c2.output());
		assertEquals("", c2.statUpdDt());
		assertTrue(chargerDao.getCollectedAt("26", "350") != null);
	}

	@Test
	@DisplayName("다른 구군에 있던 충전소가 오면 이 구군으로 옮기고 충전기는 새 목록으로")
	void moveStation() {
		chargerService.replaceStations("26", "500", List.of(
				station("TEST0002", 35.15, 129.11, charger("01", "01", "2", "50", ""), charger("02", "01", "2", "50", ""))));
		chargerService.replaceStations("26", "350", List.of(
				station("TEST0002", 35.16, 129.16, charger("03", "01", "3", "7", ""))));

		assertTrue(chargerDao.listStations("26", "500").stream().noneMatch(s -> "TEST0002".equals(s.getStatId())));
		ChargerStationDto moved = chargerDao.listStations("26", "350").getFirst();
		assertEquals("TEST0002", moved.getStatId());
		assertEquals(List.of("03"), moved.getChargers().stream().map(ChargerStationDto.Charger::chgerId).toList());
	}

	@Test
	@DisplayName("여행지 주변 충전소: 공간 조회 (ST_Distance_Sphere + ROW_NUMBER), 반경 밖은 제외")
	void nearPlan() {
		PlanPlaceDto first = planDao.getPlan(1).getPlaces().getFirst();
		chargerService.replaceStations("26", "350", List.of(
				station("TEST0003", first.getLat() + 0.001, first.getLng(), charger("01", "01", "2", "100", "")),
				station("TEST0004", first.getLat() + 0.05, first.getLng(), charger("01", "01", "2", "100", ""))));

		List<RouteChargerDto> near = chargerDao.findNearPlan(1, 2000, 3, 2000 / 111_000.0, 2000 / 88_000.0);
		List<RouteChargerDto> forFirst = near.stream().filter(r -> r.seq() == 1).toList();
		assertFalse(forFirst.isEmpty());
		assertTrue(forFirst.stream().anyMatch(r -> "TEST0003".equals(r.statId()) && r.distance() < 200 && r.available() == 1));
		assertTrue(near.stream().noneMatch(r -> "TEST0004".equals(r.statId())));
	}
}
