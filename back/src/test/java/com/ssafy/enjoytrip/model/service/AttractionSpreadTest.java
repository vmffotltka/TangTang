package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.model.dto.AttractionDto;

/** 지도 화면에 고르게 퍼진 대표 관광지 고르기 (칸마다 한 곳) */
class AttractionSpreadTest {

	static AttractionDto a(String id, String type, double lat, double lng) {
		AttractionDto a = new AttractionDto();
		a.setContentId(id);
		a.setContentTypeId(type);
		a.setLat(lat);
		a.setLng(lng);
		return a;
	}

	@Test
	@DisplayName("한가운데 몰린 100곳과 가장자리 3곳 → 가운데는 한 칸에 한 곳만, 가장자리는 모두")
	void spreadsAcrossScreen() {
		List<AttractionDto> items = new ArrayList<>();
		for (int i = 0; i < 100; i++) items.add(a("c" + i, "12", 37.5665 + (i % 10) * 0.00001, 126.978 + (i / 10) * 0.00001)); // 1m 안팎
		items.add(a("e1", "12", 37.60, 126.94));
		items.add(a("e2", "14", 37.53, 127.02));
		items.add(a("e3", "12", 37.60, 127.02));

		List<AttractionDto> picked = AttractionServiceImpl.pickSpread(items, 37.52, 126.93, 37.61, 127.03, 500);
		assertEquals(4, picked.size());
		assertEquals("c0", picked.get(0).getContentId()); // 같은 칸이면 먼저 받은 곳
	}

	@Test
	@DisplayName("같은 칸이면 관광지 · 문화시설이 숙박 · 음식점보다 먼저, 화면 밖 · 중복은 뺌")
	void prefersSightsAndSkipsOutside() {
		List<AttractionDto> items = List.of(
				a("hotel", "32", 37.5665, 126.978),
				a("food", "39", 37.5666, 126.978),
				a("palace", "12", 37.5667, 126.978),
				a("palace", "12", 37.5667, 126.978),
				a("far", "12", 35.1, 129.0));
		List<AttractionDto> picked = AttractionServiceImpl.pickSpread(items, 37.5, 126.9, 37.6, 127.0, 500);
		assertEquals(1, picked.size());
		assertEquals("palace", picked.get(0).getContentId());
	}
}
