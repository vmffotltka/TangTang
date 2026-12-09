package com.ssafy.enjoytrip.model.service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.stereotype.Service;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.AttractionDao;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.util.GeoUtil;
import com.ssafy.enjoytrip.util.PathGeo;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 낙서로 코스 만들기
 * 1) 그린 선을 들를 곳 수(N)만큼 같은 길이로 나누고, 칸마다 가운데 지점 주변 관광지를 TourAPI 에서 받음 (최대 8번, 서버 캐시 · DB 저장)
 *    + 이미 DB 에 있는 선 주변 관광지
 * 2) 선 양옆 폭 안의 후보를 선에 비춰 '선을 따라 어디쯤 · 선에서 얼마나 떨어졌는지'를 구함
 * 3) 칸마다 한 곳씩: 선에 가까울수록, 사진이 있을수록, 관광지 · 문화시설일수록 먼저. 서로 너무 가까운 곳은 빼고
 * 4) 칸이 비면(산 · 바다 위) 남은 후보 중 좋은 곳으로 채우고, 선을 따라가는 순서로 돌려줌
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class DoodleServiceImpl implements DoodleService {

	static final double MIN_LENGTH = 300;
	static final double MAX_LENGTH = 80_000;
	/** 손 떨림 정도는 무시하고 선을 단순하게 (m) */
	static final double SIMPLIFY_TOLERANCE = 15;

	private final AttractionService attractionService;
	private final AttractionDao attractionDao;

	@Override
	public Course makeCourse(List<double[]> path, int count, Theme theme) {
		if (path == null || path.size() < 2) throw ServiceException.badRequest("지도에 선을 그어 주세요.");
		if (path.size() > MAX_PATH_POINTS) throw ServiceException.badRequest("선이 너무 복잡해요. 조금 더 간단히 그려 주세요.");
		for (double[] p : path) {
			if (p == null || p.length != 2 || !GeoUtil.inKorea(p[0], p[1])) throw ServiceException.badRequest("국내 지도 위에 그려 주세요.");
		}
		int stops = Math.min(Math.max(count, MIN_STOPS), MAX_STOPS);
		PathGeo line = new PathGeo(GeoUtil.simplify(path, SIMPLIFY_TOLERANCE));
		double length = line.length();
		if (length < MIN_LENGTH) throw ServiceException.badRequest("선이 너무 짧아요. 조금 더 길게 그려 주세요.");
		if (length > MAX_LENGTH) throw ServiceException.badRequest("선이 너무 길어요. 지도를 확대해서 80km 안으로 그려 주세요.");
		int width = width(length);

		List<AttractionDto> found = collect(path, line, stops, width);
		List<Candidate> candidates = new ArrayList<>();
		for (AttractionDto a : found) {
			if (!theme(theme, a.getContentTypeId())) continue;
			PathGeo.Projection p = line.project(a.getLat(), a.getLng());
			if (p.offset() <= width) candidates.add(new Candidate(a, p.along(), p.offset()));
		}
		List<Candidate> picked = pick(candidates, length, stops, width);
		List<Stop> result = picked.stream().map(c -> new Stop(c.a.getContentId(), c.a.getContentTypeId(), c.a.getTitle(),
				c.a.getAddr(), c.a.getImage(), c.a.getLat(), c.a.getLng(), Math.round(c.along / length * 1000) / 1000.0,
				(int) Math.round(c.offset))).toList();
		return new Course((int) Math.round(length), width, candidates.size(), result);
	}

	/** 선 양옆으로 찾을 폭 - 짧게 그리면 좁게, 길게 그리면 넓게 (250m ~ 2km) */
	static int width(double length) {
		return (int) Math.round(Math.min(2000, Math.max(250, length * 0.06)));
	}

	/** 후보 모으기: 칸마다 가운데 지점 주변(TourAPI) + DB 에 있는 선 주변. 같은 관광지는 한 번만 */
	private List<AttractionDto> collect(List<double[]> path, PathGeo line, int stops, int width) {
		Map<String, AttractionDto> byId = new LinkedHashMap<>();
		double seg = line.length() / stops;
		int radius = (int) Math.min(20000, Math.max(width * 1.5, seg * 0.75));
		for (int i = 0; i < stops; i++) {
			double[] center = line.pointAt(seg * (i + 0.5));
			try {
				attractionService.findNearby(center[0], center[1], radius, "", 100).items()
						.forEach(a -> byId.putIfAbsent(a.getContentId(), a));
			} catch (ServiceException e) {
				log.warn("낙서 코스 주변 관광지 조회 실패 ({}번째 칸): {}", i + 1, e.getMessage()); // DB 에 있는 것으로만
			}
		}
		double minLat = 90, maxLat = -90, minLng = 180, maxLng = -180;
		for (double[] p : path) {
			minLat = Math.min(minLat, p[0]);
			maxLat = Math.max(maxLat, p[0]);
			minLng = Math.min(minLng, p[1]);
			maxLng = Math.max(maxLng, p[1]);
		}
		double dLat = width / 110_540.0, dLng = width / (111_320.0 * Math.cos(Math.toRadians((minLat + maxLat) / 2)));
		attractionDao.findInBounds(minLat - dLat, maxLat + dLat, minLng - dLng, maxLng + dLng, 5000)
				.forEach(a -> byId.putIfAbsent(a.getContentId(), a));
		return new ArrayList<>(byId.values());
	}

	private static final Set<String> SIGHTS = Set.of("12", "14", "15", "28", "38");

	static boolean theme(Theme theme, String contentTypeId) {
		String type = contentTypeId == null ? "" : contentTypeId;
		return switch (theme) {
			case SIGHTS -> SIGHTS.contains(type);
			case FOOD -> "39".equals(type);
			case ALL -> SIGHTS.contains(type) || "39".equals(type);
		};
	}

	/** 선 위 후보 */
	record Candidate(AttractionDto a, double along, double offset) {
	}

	/**
	 * 선을 stops 칸으로 나눠 칸마다 한 곳 → 비는 칸은 남은 후보로 채움 → 선을 따라가는 순서
	 * 두 곳은 선을 따라서도, 실제로도 minGap 보다 가까우면 같이 고르지 않음 (하트처럼 처음과 끝이 만나는 모양도)
	 */
	static List<Candidate> pick(List<Candidate> candidates, double length, int stops, int width) {
		double seg = length / stops;
		double minGap = Math.max(120, seg * 0.3);
		Comparator<Candidate> better = Comparator.comparingDouble(c -> score(c, width));
		List<Candidate> chosen = new ArrayList<>();
		for (int i = 0; i < stops; i++) {
			double from = seg * i, to = seg * (i + 1);
			boolean last = i == stops - 1;
			candidates.stream()
					.filter(c -> c.along >= from && (c.along < to || (last && c.along <= to)))
					.filter(c -> farEnough(c, chosen, minGap))
					.min(better)
					.ifPresent(chosen::add);
		}
		if (chosen.size() < stops) {
			candidates.stream().sorted(better).forEach(c -> {
				if (chosen.size() < stops && !chosen.contains(c) && farEnough(c, chosen, minGap)) chosen.add(c);
			});
		}
		chosen.sort(Comparator.comparingDouble(Candidate::along));
		return chosen;
	}

	/** 작을수록 좋음: 선에서 떨어진 정도 + 사진 없음 + 유형 (관광지 · 문화시설 < 레포츠 · 쇼핑 · 축제 < 음식점) */
	static double score(Candidate c, int width) {
		String type = c.a.getContentTypeId() == null ? "" : c.a.getContentTypeId();
		double typePenalty = switch (type) {
			case "12", "14" -> 0;
			case "15", "28", "38" -> 0.15;
			default -> 0.25;
		};
		boolean hasImage = c.a.getImage() != null && !c.a.getImage().isBlank();
		return c.offset / width + (hasImage ? 0 : 0.6) + typePenalty;
	}

	private static boolean farEnough(Candidate c, List<Candidate> chosen, double minGap) {
		for (Candidate o : chosen) {
			if (Math.abs(o.along - c.along) < minGap) return false;
			if (GeoUtil.distance(o.a.getLat(), o.a.getLng(), c.a.getLat(), c.a.getLng()) < minGap) return false;
		}
		return true;
	}
}
