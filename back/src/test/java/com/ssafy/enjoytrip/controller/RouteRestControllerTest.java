package com.ssafy.enjoytrip.controller;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.exception.ServiceException;

class RouteRestControllerTest {

	@Test
	@DisplayName("points: '위도,경도;위도,경도' (빈 칸 · 끝의 ; 는 무시), 형식이 틀리면 400")
	void parsePoints() {
		List<double[]> points = RouteRestController.parsePoints(" 37.5796,126.9770 ; 37.5658, 126.9718;");
		assertEquals(2, points.size());
		assertArrayEquals(new double[] { 37.5658, 126.9718 }, points.get(1));
		assertEquals(400, assertThrows(ServiceException.class, () -> RouteRestController.parsePoints("37.5,abc")).getStatus());
		assertEquals(400, assertThrows(ServiceException.class, () -> RouteRestController.parsePoints("37.5")).getStatus());
	}
}
