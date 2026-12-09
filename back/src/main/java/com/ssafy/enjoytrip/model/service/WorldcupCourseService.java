package com.ssafy.enjoytrip.model.service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;

import org.springframework.stereotype.Service;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.AttractionDao;
import com.ssafy.enjoytrip.model.dao.WorldcupDao;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.Course;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.CourseDay;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.CourseRequest;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.CourseStop;
import com.ssafy.enjoytrip.util.GeoUtil;

import lombok.RequiredArgsConstructor;

/**
 * 월드컵 결과로 일차별 여행 코스를 만듭니다. (서버가 장소·순서·일차를 정하고, AI는 일차 제목만 붙입니다)
 * 1) 우승지를 기준으로, 우선순위 목록 중 이동 범위 안에 있는 곳만 고릅니다. (전국 대진이면 멀리 떨어진 곳이 섞여 있으므로)
 * 2) 모자라면 우승지 주변의 저장된 관광지로 채웁니다.
 * 3) 우승지에서 출발해 가장 가까운 곳을 차례로 이어 동선을 만들고, 일차별로 고르게 나눕니다.
 */
@Service
@RequiredArgsConstructor
public class WorldcupCourseService {

	static final int MAX_IDS = 16;
	static final int MAX_DAYS = 3;
	static final int STOPS_PER_DAY = 3;
	/** 우승지에서 이 거리 안의 장소만 코스에 넣습니다. (m) */
	static final Map<String, Integer> RADIUS = Map.of("car", 40_000, "public", 20_000);
	/** 직선거리를 실제 이동 거리로 어림하는 비율과 평균 속도(km/h). 실제 길찾기가 아니라 대략적인 값입니다. */
	private static final double ROAD_FACTOR = 1.3;
	private static final Map<String, Double> SPEED = Map.of("car", 40.0, "public", 22.0);

	private final AttractionDao attractionDao;
	private final WorldcupDao worldcupDao;
	private final WorldcupAiService aiService;

	public Course plan(CourseRequest request) {
		if (request == null || request.contentIds() == null || request.contentIds().isEmpty()) throw ServiceException.badRequest("코스를 만들 여행지를 골라주세요.");
		int days = request.days() == null ? 1 : request.days();
		if (days < 1 || days > MAX_DAYS) throw ServiceException.badRequest("여행 기간은 1~" + MAX_DAYS + "일로 골라주세요.");
		String transport = "public".equals(request.transport()) ? "public" : "car";
		Set<String> ids = new LinkedHashSet<>();
		for (String id : request.contentIds()) {
			if (id == null || !id.matches("^A?\\d{1,15}$")) throw ServiceException.badRequest("여행지 정보가 올바르지 않습니다.");
			ids.add(id);
		}
		if (ids.size() > MAX_IDS) throw ServiceException.badRequest("여행지는 최대 " + MAX_IDS + "곳까지 보낼 수 있습니다.");

		// 브라우저가 보낸 이름·좌표는 쓰지 않고 DB에 저장된 관광지 정보로 다시 확인합니다.
		Map<String, AttractionDto> found = attractionDao.findByIds(ids);
		List<AttractionDto> ranked = ids.stream().map(found::get).filter(Objects::nonNull).filter(a -> GeoUtil.inKorea(a.getLat(), a.getLng())).toList();
		if (ranked.isEmpty()) throw ServiceException.notFound("코스를 만들 여행지 정보를 찾지 못했어요.");

		AttractionDto anchor = ranked.getFirst();
		int target = days * STOPS_PER_DAY;
		int radius = RADIUS.get(transport);
		List<AttractionDto> picked = new ArrayList<>();
		int skipped = 0;
		for (AttractionDto a : ranked) {
			if (picked.size() == target) break;
			if (a != anchor && sameSpot(picked, a)) continue;
			if (a == anchor || GeoUtil.distance(anchor.getLat(), anchor.getLng(), a.getLat(), a.getLng()) <= radius) picked.add(a);
			else skipped++;
		}
		int fromTournament = picked.size();
		if (picked.size() < target) {
			// 우승지 주변(이동 범위의 절반 안)의 저장된 관광지로 채웁니다.
			double half = radius / 2.0;
			double dLat = half / 111_000.0;
			double dLng = half / (111_000.0 * Math.cos(Math.toRadians(anchor.getLat())));
			Set<String> exclude = new LinkedHashSet<>(ids);
			for (AttractionDto a : worldcupDao.findNearby(anchor.getLat(), anchor.getLng(), dLat, dLng, exclude, target * 3)) {
				if (picked.size() == target) break;
				if (GeoUtil.inKorea(a.getLat(), a.getLng()) && GeoUtil.distance(anchor.getLat(), anchor.getLng(), a.getLat(), a.getLng()) <= half && !sameSpot(picked, a)) picked.add(a);
			}
		}
		Set<String> tournamentIds = new LinkedHashSet<>(picked.subList(0, fromTournament).stream().map(AttractionDto::getContentId).toList());

		List<AttractionDto> route = nearestNeighbor(picked);
		int dayCount = Math.min(days, route.size());
		List<List<AttractionDto>> split = split(route, dayCount);

		List<CourseDay> plan = new ArrayList<>();
		List<List<Map<String, String>>> forAi = new ArrayList<>();
		int total = 0;
		for (int d = 0; d < split.size(); d++) {
			List<CourseStop> stops = new ArrayList<>();
			int distance = 0, minutes = 0;
			AttractionDto previous = null;
			for (AttractionDto a : split.get(d)) {
				Integer leg = null, legMinutes = null;
				if (previous != null) {
					leg = (int) Math.round(GeoUtil.distance(previous.getLat(), previous.getLng(), a.getLat(), a.getLng()));
					legMinutes = minutes(leg, transport);
					distance += leg;
					minutes += legMinutes;
				}
				stops.add(new CourseStop(a.getContentId(), a.getTitle(), nullToEmpty(a.getAddr()), safeImage(a.getImage()), a.getLat(), a.getLng(), d + 1, tournamentIds.contains(a.getContentId()), leg, legMinutes));
				previous = a;
			}
			total += distance;
			plan.add(new CourseDay(d + 1, defaultTitle(split.get(d)), "", List.copyOf(stops), distance, minutes));
			forAi.add(split.get(d).stream().map(a -> Map.of("title", a.getTitle(), "overview", shorten(a.getOverview(), 160))).toList());
		}

		List<WorldcupAiService.DayLabel> labels = aiService.labelCourse(forAi);
		boolean aiUsed = labels.size() == plan.size();
		if (aiUsed) {
			for (int i = 0; i < plan.size(); i++) {
				CourseDay day = plan.get(i);
				plan.set(i, new CourseDay(day.day(), labels.get(i).title(), labels.get(i).note(), day.stops(), day.distance(), day.moveMinutes()));
			}
		}
		return new Course(dayCount, transport, List.copyOf(plan), total, aiUsed, notice(anchor, picked.size() - fromTournament, skipped, dayCount < days));
	}

	/** 같은 장소가 다른 이름으로 두 번 등록된 경우(예: '○○휴양림'과 '○○휴양림 퇴적암층')를 거르기 위한 최소 간격 (m) */
	static final int SAME_SPOT = 200;

	private static boolean sameSpot(List<AttractionDto> picked, AttractionDto a) {
		return picked.stream().anyMatch(p -> GeoUtil.distance(p.getLat(), p.getLng(), a.getLat(), a.getLng()) < SAME_SPOT);
	}

	/** 우승지에서 출발해 아직 들르지 않은 곳 중 가장 가까운 곳을 차례로 잇습니다. (장소가 많지 않아 이 정도로 충분합니다) */
	static List<AttractionDto> nearestNeighbor(List<AttractionDto> places) {
		List<AttractionDto> left = new ArrayList<>(places.subList(1, places.size()));
		List<AttractionDto> route = new ArrayList<>(List.of(places.getFirst()));
		while (!left.isEmpty()) {
			AttractionDto last = route.getLast();
			AttractionDto next = left.stream().min(Comparator.comparingDouble(a -> GeoUtil.distance(last.getLat(), last.getLng(), a.getLat(), a.getLng()))).orElseThrow();
			route.add(next);
			left.remove(next);
		}
		return route;
	}

	/** 순서를 유지한 채 일차별로 고르게 나눕니다. (예: 8곳·3일 → 3, 3, 2) */
	static List<List<AttractionDto>> split(List<AttractionDto> route, int days) {
		List<List<AttractionDto>> result = new ArrayList<>();
		int base = route.size() / days, extra = route.size() % days, from = 0;
		for (int d = 0; d < days; d++) {
			int size = base + (d < extra ? 1 : 0);
			result.add(List.copyOf(route.subList(from, from + size)));
			from += size;
		}
		return result;
	}

	static int minutes(int meters, String transport) {
		return Math.max(5, (int) Math.round(meters * ROAD_FACTOR / 1000.0 / SPEED.get(transport) * 60));
	}

	private static String defaultTitle(List<AttractionDto> stops) {
		return stops.getFirst().getTitle() + (stops.size() > 1 ? " 외 " + (stops.size() - 1) + "곳" : "");
	}

	private static String notice(AttractionDto anchor, int nearbyAdded, int skipped, boolean shortened) {
		StringBuilder text = new StringBuilder("우승한 '" + anchor.getTitle() + "'에서 출발해 가까운 곳부터 이어지도록 동선을 짰어요.");
		if (skipped > 0) text.append(" 대진 상위 여행지 중 너무 멀리 떨어진 ").append(skipped).append("곳은 뺐어요.");
		if (nearbyAdded > 0) text.append(" 우승지 근처 관광지 ").append(nearbyAdded).append("곳을 더했어요.");
		if (shortened) text.append(" 근처에 들를 곳이 부족해 일정을 줄였어요.");
		text.append(" 이동 시간은 직선거리로 어림한 값이라 실제와 다를 수 있어요.");
		return text.toString();
	}

	private static String safeImage(String image) {
		return image != null && image.matches("^https?://[^\\s]+$") ? image : "";
	}

	private static String nullToEmpty(String value) {
		return value == null ? "" : value;
	}

	private static String shorten(String value, int limit) {
		String text = value == null ? "" : org.jsoup.Jsoup.parse(value).text();
		return text.substring(0, Math.min(limit, text.length()));
	}
}
