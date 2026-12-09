package com.ssafy.enjoytrip.util;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class GeoUtilTest {

	@Test
	@DisplayName("선 단순화: 일직선 위의 점은 빼고, 꺾이는 모퉁이와 처음 · 끝은 남김")
	void simplify() {
		List<double[]> path = new ArrayList<>();
		for (int i = 0; i <= 10; i++) path.add(new double[] { 37.5, 127.0 + i * 0.001 }); // 동쪽으로 일직선 약 880m
		for (int i = 1; i <= 10; i++) path.add(new double[] { 37.5 + i * 0.001, 127.01 }); // 모퉁이에서 북쪽으로

		List<double[]> simple = GeoUtil.simplify(path, 4);
		assertEquals(3, simple.size());
		assertArrayEquals(new double[] { 37.5, 127.0 }, simple.get(0));
		assertArrayEquals(new double[] { 37.5, 127.01 }, simple.get(1));
		assertArrayEquals(new double[] { 37.51, 127.01 }, simple.get(2));
	}

	@Test
	@DisplayName("선 단순화: 허용 오차보다 크게 벗어난 점은 남김")
	void simplifyKeepsBump() {
		List<double[]> path = List.of(new double[] { 37.5, 127.0 }, new double[] { 37.5001, 127.001 }, new double[] { 37.5, 127.002 });
		assertEquals(3, GeoUtil.simplify(path, 4).size()); // 가운데 점은 약 11m 벗어남
		assertEquals(2, GeoUtil.simplify(path, 20).size());
	}
}
