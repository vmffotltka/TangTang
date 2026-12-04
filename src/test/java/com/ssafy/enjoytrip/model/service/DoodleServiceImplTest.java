package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.anyDouble;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.AttractionDao;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.AttractionPage;
import com.ssafy.enjoytrip.model.service.DoodleService.Course;
import com.ssafy.enjoytrip.model.service.DoodleService.Stop;
import com.ssafy.enjoytrip.model.service.DoodleService.Theme;

/** 낙서로 코스 만들기 - TourAPI(주변 관광지) · DB 는 가짜로 */
class DoodleServiceImplTest {

	static final double LAT = 37.5665, LNG = 126.978;
	static final double D_LNG_1KM = 1000 / (111_320 * Math.cos(Math.toRadians(LAT)));
	static final double D_LAT_1KM = 1000 / 110_540.0;

	AttractionService attractions = mock(AttractionService.class);
	AttractionDao dao = mock(AttractionDao.class);
	DoodleServiceImpl service = new DoodleServiceImpl(attractions, dao);
	List<AttractionDto> nearby = new ArrayList<>();
	List<AttractionDto> stored = new ArrayList<>();

	/** 시청에서 동쪽 km 만큼, 북쪽 northM(m) 떨어진 곳 */
	static AttractionDto at(String id, String type, double eastKm, double northM, boolean image) {
		AttractionDto a = new AttractionDto();
		a.setContentId(id);
		a.setContentTypeId(type);
		a.setTitle(id);
		a.setLat(LAT + northM / 110_540.0);
		a.setLng(LNG + eastKm * D_LNG_1KM);
		a.setImage(image ? "https://img/" + id + ".jpg" : "");
		return a;
	}

	/** 동쪽으로 km 만큼 그은 선 (점 여러 개) */
	static List<double[]> eastLine(double km) {
		List<double[]> path = new ArrayList<>();
		for (int i = 0; i <= 20; i++) path.add(new double[] { LAT, LNG + km * D_LNG_1KM * i / 20 });
		return path;
	}

	@BeforeEach
	void sources() {
		when(attractions.findNearby(anyDouble(), anyDouble(), anyInt(), anyString(), anyInt()))
				.thenAnswer(inv -> new AttractionPage(nearby, nearby.size(), false, 0));
		when(dao.findInBounds(anyDouble(), anyDouble(), anyDouble(), anyDouble(), anyInt())).thenAnswer(inv -> stored);
	}

	@Test
	@DisplayName("4km 선, 4곳: 1km 칸마다 한 곳씩 선을 따라가는 순서로 (폭 250m 밖 · 숙박은 뺌)")
	void onePerSegmentInOrder() {
		nearby.addAll(List.of(
				at("d", "12", 3.5, 50, true), at("b", "14", 1.4, -80, true), at("a", "12", 0.3, 30, true),
				at("c", "39", 2.6, 100, true), at("far", "12", 1.5, 900, true), at("hotel", "32", 2.2, 0, true)));

		Course course = service.makeCourse(eastLine(4), 4, Theme.ALL);
		assertEquals(4000, course.length(), 5);
		assertEquals(250, course.width());
		assertEquals(List.of("a", "b", "c", "d"), course.stops().stream().map(Stop::contentId).toList());
		Stop b = course.stops().get(1);
		assertEquals(0.35, b.progress(), 0.01);
		assertEquals(80, b.offset(), 2);
		verify(attractions, times(4)).findNearby(anyDouble(), anyDouble(), anyInt(), anyString(), anyInt()); // 칸마다 한 번
	}

	@Test
	@DisplayName("같은 칸이면 선에 가깝고 사진 있는 관광지 먼저 (DB 에 있던 곳도 후보)")
	void prefersCloseWithPhoto() {
		nearby.addAll(List.of(at("noPhoto", "12", 0.5, 0, false), at("farther", "12", 0.6, 150, true), at("food", "39", 0.4, 20, true)));
		stored.add(at("closest", "14", 0.5, 10, true));

		Course course = service.makeCourse(eastLine(4), 3, Theme.ALL);
		assertEquals("closest", course.stops().get(0).contentId());
	}

	@Test
	@DisplayName("빈 칸(산 · 바다 위)은 남은 좋은 후보로 채우되, 서로 너무 가까운 곳은 같이 고르지 않음")
	void fillsEmptySegments() {
		nearby.addAll(List.of(at("a1", "12", 0.2, 0, true), at("a2", "12", 0.25, 0, true), at("a3", "12", 0.9, 0, true),
				at("z", "12", 3.8, 0, true)));

		Course course = service.makeCourse(eastLine(4), 4, Theme.ALL);
		List<String> ids = course.stops().stream().map(Stop::contentId).toList();
		assertEquals(List.of("a1", "a3", "z"), ids); // a2 는 a1 과 50m - 같이 넣지 않음
	}

	@Test
	@DisplayName("하트처럼 처음과 끝이 만나는 선: 출발점 근처의 같은 곳을 두 번 고르지 않음")
	void closedShape() {
		// 정사각형 고리 (한 변 1km), 시작점 = 끝점
		List<double[]> loop = List.of(new double[] { LAT, LNG }, new double[] { LAT, LNG + D_LNG_1KM },
				new double[] { LAT + D_LAT_1KM, LNG + D_LNG_1KM }, new double[] { LAT + D_LAT_1KM, LNG }, new double[] { LAT, LNG });
		nearby.addAll(List.of(at("start", "12", 0.02, 10, true), at("start2", "12", 0.0, 60, true),
				at("east", "12", 1.0, 500, true), at("north", "12", 0.5, 1000, true)));

		Course course = service.makeCourse(loop, 4, Theme.ALL);
		List<String> ids = course.stops().stream().map(Stop::contentId).toList();
		assertTrue(ids.contains("start") ^ ids.contains("start2"), ids.toString());
		assertTrue(ids.containsAll(List.of("east", "north")));
	}

	@Test
	@DisplayName("테마: 먹거리는 음식점만, 볼거리는 음식점 빼고")
	void themes() {
		nearby.addAll(List.of(at("sight", "12", 0.5, 0, true), at("food", "39", 2.5, 0, true)));
		assertEquals(List.of("food"), service.makeCourse(eastLine(4), 3, Theme.FOOD).stops().stream().map(Stop::contentId).toList());
		assertEquals(List.of("sight"), service.makeCourse(eastLine(4), 3, Theme.SIGHTS).stops().stream().map(Stop::contentId).toList());
		assertEquals(Theme.ALL, Theme.of("weird"));
	}

	@Test
	@DisplayName("TourAPI 가 실패해도 DB 에 있는 곳으로 코스를 만듦")
	void tourApiFailure() {
		when(attractions.findNearby(anyDouble(), anyDouble(), anyInt(), anyString(), anyInt()))
				.thenThrow(new ServiceException(502, "TourAPI 오류"));
		stored.add(at("db", "12", 1.0, 0, true));
		assertEquals("db", service.makeCourse(eastLine(4), 3, Theme.ALL).stops().get(0).contentId());
	}

	@Test
	@DisplayName("너무 짧거나 · 국외거나 · 선이 없으면 400")
	void validation() {
		assertEquals(400, assertThrows(ServiceException.class, () -> service.makeCourse(eastLine(0.1), 3, Theme.ALL)).getStatus());
		assertEquals(400, assertThrows(ServiceException.class,
				() -> service.makeCourse(List.of(new double[] { 35.68, 139.7 }, new double[] { 35.69, 139.8 }), 3, Theme.ALL)).getStatus());
		assertEquals(400, assertThrows(ServiceException.class, () -> service.makeCourse(List.of(), 3, Theme.ALL)).getStatus());
		assertFalse(DoodleServiceImpl.width(100_000) > 2000);
	}
}
