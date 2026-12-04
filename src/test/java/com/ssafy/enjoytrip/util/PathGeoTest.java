package com.ssafy.enjoytrip.util;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class PathGeoTest {

	// 서울 시청에서 동쪽으로 약 2km → 북쪽으로 약 1km (ㄱ자를 뒤집은 모양)
	static final double LAT = 37.5665, LNG = 126.978;
	static final double D_LNG_1KM = 1000 / (111_320 * Math.cos(Math.toRadians(LAT)));
	static final double D_LAT_1KM = 1000 / 110_540.0;
	final PathGeo line = new PathGeo(List.of(new double[] { LAT, LNG }, new double[] { LAT, LNG + 2 * D_LNG_1KM },
			new double[] { LAT + D_LAT_1KM, LNG + 2 * D_LNG_1KM }));

	@Test
	@DisplayName("선 길이: 2km + 1km")
	void length() {
		assertEquals(3000, line.length(), 1);
	}

	@Test
	@DisplayName("점을 선에 비추기: 첫 구간 1km 지점의 북쪽 200m → 선을 따라 1km, 선에서 200m")
	void project() {
		PathGeo.Projection p = line.project(LAT + 0.2 * D_LAT_1KM, LNG + D_LNG_1KM);
		assertEquals(1000, p.along(), 1);
		assertEquals(200, p.offset(), 1);
		// 꺾인 뒤 구간 옆 (동쪽 300m) → 선을 따라 2.5km
		PathGeo.Projection q = line.project(LAT + 0.5 * D_LAT_1KM, LNG + 2.3 * D_LNG_1KM);
		assertEquals(2500, q.along(), 1);
		assertEquals(300, q.offset(), 1);
	}

	@Test
	@DisplayName("선을 따라 간 지점: 2.5km 는 꺾인 뒤 북쪽으로 500m, 범위를 넘으면 끝점")
	void pointAt() {
		double[] p = line.pointAt(2500);
		assertEquals(LAT + 0.5 * D_LAT_1KM, p[0], 1e-6);
		assertEquals(LNG + 2 * D_LNG_1KM, p[1], 1e-6);
		double[] end = line.pointAt(99_999);
		assertEquals(LAT + D_LAT_1KM, end[0], 1e-6);
	}
}
