package com.ssafy.enjoytrip.model.service;

import java.time.Duration;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.KakaoNaviClient;
import com.ssafy.enjoytrip.util.GeoUtil;
import com.ssafy.enjoytrip.util.TtlCache;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 여행 동선
 * - 이어지는 지점들을 카카오 길찾기 한 번(경유지 포함 최대 32곳)으로 물어보고, 구간마다 도로 좌표를 받음
 * - 한 번에 찾지 못하면(가까운 지점 · 도로가 없는 곳이 섞임) 구간마다 따로 물어보고, 그래도 안 되는 구간만 직선
 * - 아주 가까운 두 곳(30m 안)은 물어보지 않고 직선 (카카오는 5m 안이면 실패)
 * - 키가 없거나 카카오 API 오류면 전부 직선으로 돌려줌 (화면은 그대로 동작, 오류 결과는 캐시하지 않아 다음에 다시 시도)
 * - 같은 지점 목록은 하루 동안 다시 부르지 않음
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class RouteServiceImpl implements RouteService {

	/** 이보다 가까운 두 지점은 길찾기 없이 직선 (m) */
	static final double MIN_ROAD_DISTANCE = 30;
	/** 도로 좌표 단순화 허용 오차 (m) - 지도에서 구분되지 않을 만큼 */
	static final double SIMPLIFY_TOLERANCE = 4;

	private final KakaoNaviClient navi;
	private final TtlCache<String, Route> cache = new TtlCache<>(Duration.ofHours(24), 1000);

	@Override
	public Route getRoute(List<double[]> points) {
		if (points == null || points.size() < 2) throw ServiceException.badRequest("동선은 두 곳 이상이어야 합니다.");
		if (points.size() > MAX_POINTS) throw ServiceException.badRequest("동선은 한 번에 " + MAX_POINTS + "곳까지 그릴 수 있습니다.");
		for (double[] p : points) {
			if (p.length != 2 || !GeoUtil.inKorea(p[0], p[1])) throw ServiceException.badRequest("국내 좌표(위도,경도)만 그릴 수 있습니다.");
		}
		if (!navi.hasKey()) return straightRoute(points);

		String key = points.stream().map(p -> String.format("%.5f,%.5f", p[0], p[1])).collect(Collectors.joining(";"));
		try {
			return cache.get(key, () -> load(points));
		} catch (ServiceException e) {
			log.warn("길찾기 실패, 직선으로 대신함 ({}곳): {}", points.size(), e.getMessage());
			return straightRoute(points);
		}
	}

	private Route load(List<double[]> points) {
		int n = points.size() - 1;
		Leg[] legs = new Leg[n];
		int i = 0;
		while (i < n) {
			if (tooClose(points, i)) {
				legs[i] = straight(points.get(i), points.get(i + 1));
				i++;
				continue;
			}
			// i 번째 구간부터 이어지는 '길찾기 할' 구간들을 한 번에 (지점 32곳까지)
			int j = i;
			while (j + 1 < n && !tooClose(points, j + 1) && (j + 1 - i) + 2 <= KakaoNaviClient.MAX_POINTS) j++;
			List<KakaoNaviClient.Leg> found = navi.directions(points.subList(i, j + 2));
			for (int k = i; k <= j; k++) {
				KakaoNaviClient.Leg road;
				if (found != null) {
					road = found.get(k - i);
				} else if (j > i) {
					List<KakaoNaviClient.Leg> single = navi.directions(points.subList(k, k + 2));
					road = single == null ? null : single.get(0);
				} else {
					road = null;
				}
				legs[k] = road == null ? straight(points.get(k), points.get(k + 1)) : roadLeg(road, points.get(k), points.get(k + 1));
			}
			i = j + 1;
		}
		return assemble(Arrays.asList(legs));
	}

	private static boolean tooClose(List<double[]> points, int leg) {
		double[] a = points.get(leg), b = points.get(leg + 1);
		return GeoUtil.distance(a[0], a[1], b[0], b[1]) < MIN_ROAD_DISTANCE;
	}

	/** 도로 좌표 앞뒤에 두 지점을 붙여(핀과 도로가 이어지도록) 단순화 */
	private static Leg roadLeg(KakaoNaviClient.Leg road, double[] from, double[] to) {
		List<double[]> path = new ArrayList<>(road.path().size() + 2);
		path.add(from);
		path.addAll(road.path());
		path.add(to);
		List<double[]> simple = GeoUtil.simplify(path, SIMPLIFY_TOLERANCE).stream().map(RouteServiceImpl::round).toList();
		return new Leg(road.distance(), road.duration(), true, simple);
	}

	private static Leg straight(double[] from, double[] to) {
		int distance = (int) Math.round(GeoUtil.distance(from[0], from[1], to[0], to[1]));
		return new Leg(distance, 0, false, List.of(round(from), round(to)));
	}

	static Route straightRoute(List<double[]> points) {
		List<Leg> legs = new ArrayList<>();
		for (int i = 0; i + 1 < points.size(); i++) legs.add(straight(points.get(i), points.get(i + 1)));
		return assemble(legs);
	}

	private static Route assemble(List<Leg> legs) {
		int distance = legs.stream().mapToInt(Leg::distance).sum();
		int duration = legs.stream().mapToInt(Leg::duration).sum();
		return new Route(distance, duration, legs.stream().allMatch(Leg::road), legs);
	}

	/** 응답 크기를 줄이려고 소수 6자리 (약 0.1m) */
	private static double[] round(double[] p) {
		return new double[] { Math.round(p[0] * 1e6) / 1e6, Math.round(p[1] * 1e6) / 1e6 };
	}
}
