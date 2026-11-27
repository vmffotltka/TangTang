package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.IntStream;

import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.AttractionDao;
import com.ssafy.enjoytrip.model.dao.WorldcupDao;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.CourseRequest;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.CourseStop;
import com.ssafy.enjoytrip.util.GeoUtil;

class WorldcupCourseServiceTest {

	private final AttractionDao attractionDao = mock(AttractionDao.class);
	private final WorldcupDao worldcupDao = mock(WorldcupDao.class);
	private final WorldcupAiService ai = mock(WorldcupAiService.class);
	private final WorldcupCourseService service = new WorldcupCourseService(attractionDao, worldcupDao, ai);

	static AttractionDto place(String id, double lat, double lng) {
		AttractionDto a = new AttractionDto();
		a.setContentId(id);
		a.setTitle("장소" + id);
		a.setAddr("주소" + id);
		a.setLat(lat);
		a.setLng(lng);
		a.setImage("https://example.com/" + id + ".jpg");
		a.setOverview("소개" + id);
		return a;
	}

	private void stored(AttractionDto... places) {
		Map<String, AttractionDto> map = new LinkedHashMap<>();
		for (AttractionDto p : places) map.put(p.getContentId(), p);
		when(attractionDao.findByIds(anyCollection())).thenReturn(map);
	}

	@Test
	void buildsDayCourseAroundWinnerSkippingFarPlacesAndFillingNearby() {
		var winner = place("1", 35.1587, 129.1604); // 해운대
		var near1 = place("2", 35.1530, 129.1186); // 광안리 쪽
		var far = place("3", 37.5796, 126.9770); // 서울
		var near2 = place("4", 35.0988, 129.0359); // 남포 쪽
		stored(winner, near1, far, near2);
		var fill1 = place("11", 35.1700, 129.1750);
		var fill2 = place("12", 35.1450, 129.1350);
		var tooFar = place("13", 35.5400, 129.3100); // 울산 쪽, 이동 범위 절반(20km) 밖
		var fill3 = place("14", 35.1630, 129.1630);
		var duplicate = place("15", 35.1588, 129.1605); // 우승지와 사실상 같은 자리(다른 이름으로 등록된 같은 장소)
		when(worldcupDao.findNearby(anyDouble(), anyDouble(), anyDouble(), anyDouble(), anyCollection(), anyInt())).thenReturn(List.of(duplicate, fill1, fill2, tooFar, fill3));
		when(ai.labelCourse(anyList())).thenReturn(List.of());

		var course = service.plan(new CourseRequest(List.of("1", "2", "3", "4"), 2, "car"));

		assertEquals(2, course.days());
		assertEquals(List.of(3, 3), course.plan().stream().map(d -> d.stops().size()).toList());
		List<CourseStop> stops = course.plan().stream().flatMap(d -> d.stops().stream()).toList();
		assertEquals("1", stops.getFirst().contentId(), "우승지에서 출발합니다.");
		var ids = stops.stream().map(CourseStop::contentId).toList();
		assertFalse(ids.contains("3"), "이동 범위 밖의 대진 상위 여행지는 뺍니다.");
		assertFalse(ids.contains("13"), "주변 보충도 범위 안에서만 합니다.");
		assertFalse(ids.contains("15"), "이미 고른 곳과 200m 안에 있는 곳은 같은 장소로 보고 뺍니다.");
		assertTrue(ids.containsAll(List.of("2", "4", "11", "12", "14")));
		assertTrue(stops.stream().filter(s -> List.of("1", "2", "4").contains(s.contentId())).allMatch(CourseStop::fromTournament));
		assertTrue(stops.stream().filter(s -> s.contentId().startsWith("1") && s.contentId().length() == 2).noneMatch(CourseStop::fromTournament));

		// 동선: 우승지 다음은 남은 곳 중 가장 가까운 곳
		var rest = stops.subList(1, stops.size());
		var nearest = rest.stream().min((a, b) -> Double.compare(GeoUtil.distance(winner.getLat(), winner.getLng(), a.lat(), a.lng()), GeoUtil.distance(winner.getLat(), winner.getLng(), b.lat(), b.lng()))).orElseThrow();
		assertEquals(nearest.contentId(), stops.get(1).contentId());

		course.plan().forEach(day -> {
			assertNull(day.stops().getFirst().legDistance(), "하루의 첫 장소는 이동 구간이 없습니다.");
			assertTrue(day.stops().stream().skip(1).allMatch(s -> s.legDistance() != null && s.legMinutes() >= 5));
			assertEquals(day.stops().stream().skip(1).mapToInt(CourseStop::legDistance).sum(), day.distance());
		});
		assertFalse(course.aiUsed());
		assertTrue(course.plan().getFirst().title().startsWith("장소1 외 2곳"));
		assertTrue(course.notice().contains("1곳은 뺐어요") && course.notice().contains("3곳을 더했어요"), course.notice());
	}

	@Test
	void usesAiTitlesOnlyWhenEveryDayIsLabelled() {
		stored(place("1", 35.1587, 129.1604), place("2", 35.1530, 129.1186), place("4", 35.0988, 129.0359));
		when(worldcupDao.findNearby(anyDouble(), anyDouble(), anyDouble(), anyDouble(), anyCollection(), anyInt())).thenReturn(List.of());
		when(ai.labelCourse(anyList())).thenReturn(List.of(new WorldcupAiService.DayLabel("해변 산책 코스", "바닷가를 따라 걷는 일정이에요.")));

		var course = service.plan(new CourseRequest(List.of("1", "2", "4"), 1, "public"));
		assertTrue(course.aiUsed());
		assertEquals("public", course.transport());
		assertEquals("해변 산책 코스", course.plan().getFirst().title());
	}

	@Test
	void shortensTripWhenThereAreNotEnoughPlaces() {
		stored(place("1", 35.1587, 129.1604));
		when(worldcupDao.findNearby(anyDouble(), anyDouble(), anyDouble(), anyDouble(), anyCollection(), anyInt())).thenReturn(List.of());
		when(ai.labelCourse(anyList())).thenReturn(List.of());

		var course = service.plan(new CourseRequest(List.of("1"), 3, "car"));
		assertEquals(1, course.days());
		assertTrue(course.notice().contains("일정을 줄였어요"));
	}

	@Test
	void validatesRequestBeforeQueryingDatabase() {
		assertEquals(400, assertThrows(ServiceException.class, () -> service.plan(new CourseRequest(List.of(), 1, "car"))).getStatus());
		assertEquals(400, assertThrows(ServiceException.class, () -> service.plan(new CourseRequest(List.of("1"), 4, "car"))).getStatus());
		assertEquals(400, assertThrows(ServiceException.class, () -> service.plan(new CourseRequest(List.of("1; drop"), 1, "car"))).getStatus());
		var many = IntStream.rangeClosed(1, 17).mapToObj(String::valueOf).toList();
		assertEquals(400, assertThrows(ServiceException.class, () -> service.plan(new CourseRequest(many, 1, "car"))).getStatus());
		verifyNoInteractions(attractionDao, worldcupDao, ai);

		when(attractionDao.findByIds(anyCollection())).thenReturn(Map.of());
		assertEquals(404, assertThrows(ServiceException.class, () -> service.plan(new CourseRequest(List.of("1"), 1, "car"))).getStatus());
	}

	@Test
	void splitsRouteEvenlyInOrder() {
		var route = IntStream.rangeClosed(1, 8).mapToObj(i -> place(String.valueOf(i), 35, 129)).toList();
		assertEquals(List.of(3, 3, 2), WorldcupCourseService.split(route, 3).stream().map(List::size).toList());
		assertEquals(29, WorldcupCourseService.minutes(15_000, "car")); // 15km × 1.3 ÷ 40km/h = 29.25분
		assertEquals(5, WorldcupCourseService.minutes(300, "public"), "아주 가까워도 최소 5분으로 잡습니다.");
	}
}
