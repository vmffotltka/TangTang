package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.KakaoNaviClient;
import com.ssafy.enjoytrip.model.service.RouteService.Route;

/** 여행 동선 - 카카오 길찾기는 가짜로 */
class RouteServiceImplTest {

	KakaoNaviClient navi = mock(KakaoNaviClient.class);
	RouteServiceImpl service = new RouteServiceImpl(navi);

	// 경복궁 → 배재학당역사박물관 → 동대문역사문화공원
	static final double[] A = { 37.5796, 126.9770 };
	static final double[] B = { 37.5658, 126.9718 };
	static final double[] C = { 37.5653, 127.0090 };

	static KakaoNaviClient.Leg leg(int distance, int duration, double[] from, double[] to) {
		double[] mid = { (from[0] + to[0]) / 2 + 0.003, (from[1] + to[1]) / 2 }; // 직선에서 300m 남짓 벗어난 도로
		return new KakaoNaviClient.Leg(distance, duration, List.of(from, mid, to));
	}

	@BeforeEach
	void key() {
		when(navi.hasKey()).thenReturn(true);
	}

	@Test
	@DisplayName("이어지는 지점은 한 번에 물어보고, 구간마다 도로 거리 · 시간 · 좌표, 같은 동선은 캐시")
	void roadRoute() {
		when(navi.directions(any())).thenReturn(List.of(leg(2250, 596, A, B), leg(4421, 1106, B, C)));

		Route r = service.getRoute(List.of(A, B, C));
		assertTrue(r.road());
		assertEquals(6671, r.distance());
		assertEquals(1702, r.duration());
		assertEquals(2, r.legs().size());
		assertEquals(3, r.legs().get(0).path().size()); // 핀 → 도로 → 핀

		service.getRoute(List.of(A, B, C));
		verify(navi, times(1)).directions(any());
	}

	@Test
	@DisplayName("한 번에 못 찾으면 구간마다 다시 묻고, 그래도 못 찾은 구간만 직선")
	void fallbackPerLeg() {
		when(navi.directions(argThat(p -> p != null && p.size() == 3))).thenReturn(null);
		when(navi.directions(argThat(p -> p != null && p.size() == 2 && p.get(0) == A))).thenReturn(List.of(leg(2250, 596, A, B)));
		when(navi.directions(argThat(p -> p != null && p.size() == 2 && p.get(0) == B))).thenReturn(null);

		Route r = service.getRoute(List.of(A, B, C));
		assertFalse(r.road());
		assertTrue(r.legs().get(0).road());
		assertFalse(r.legs().get(1).road());
		assertEquals(2, r.legs().get(1).path().size());
		assertEquals(0, r.legs().get(1).duration());
		assertEquals(596, r.duration());
	}

	@Test
	@DisplayName("30m 안의 두 곳은 길찾기 없이 직선, 나머지 구간만 물어봄")
	void closePointsAreStraight() {
		double[] nearA = { A[0] + 0.0001, A[1] }; // 약 11m
		when(navi.directions(any())).thenReturn(List.of(leg(2250, 596, nearA, B)));

		Route r = service.getRoute(List.of(A, nearA, B));
		assertFalse(r.legs().get(0).road());
		assertTrue(r.legs().get(1).road());
		verify(navi, times(1)).directions(argThat(p -> p.size() == 2 && p.get(0) == nearA));
	}

	@Test
	@DisplayName("지점이 많으면 32곳씩 나눠 물어봄 (앞 묶음의 마지막 지점에서 이어서)")
	void splitsLongRoutes() {
		List<double[]> points = new ArrayList<>();
		for (int i = 0; i < 40; i++) points.add(new double[] { 37.50 + i * 0.002, 127.0 });
		when(navi.directions(any())).thenAnswer(inv -> {
			List<double[]> p = inv.getArgument(0);
			List<KakaoNaviClient.Leg> legs = new ArrayList<>();
			for (int i = 0; i + 1 < p.size(); i++) legs.add(leg(250, 60, p.get(i), p.get(i + 1)));
			return legs;
		});

		Route r = service.getRoute(points);
		assertEquals(39, r.legs().size());
		assertTrue(r.road());
		verify(navi).directions(argThat(p -> p.size() == 32));
		verify(navi).directions(argThat(p -> p.size() == 9));
	}

	@Test
	@DisplayName("키가 없으면 카카오를 부르지 않고 직선")
	void noKey() {
		when(navi.hasKey()).thenReturn(false);
		Route r = service.getRoute(List.of(A, B));
		assertFalse(r.road());
		verify(navi, never()).directions(any());
	}

	@Test
	@DisplayName("카카오 API 오류면 직선으로 돌려주고, 실패는 캐시하지 않아 다음에 다시 시도")
	void apiErrorIsNotCached() {
		when(navi.directions(any())).thenThrow(new ServiceException(502, "카카오 길찾기 오류 500"));
		assertFalse(service.getRoute(List.of(A, B)).road());
		service.getRoute(List.of(A, B));
		verify(navi, times(2)).directions(any());
	}

	@Test
	@DisplayName("한 곳뿐이거나 국외 좌표면 400")
	void validation() {
		assertEquals(400, assertThrows(ServiceException.class, () -> service.getRoute(List.of(A))).getStatus());
		assertEquals(400, assertThrows(ServiceException.class, () -> service.getRoute(List.of(A, new double[] { 35.68, 139.76 }))).getStatus());
	}
}
