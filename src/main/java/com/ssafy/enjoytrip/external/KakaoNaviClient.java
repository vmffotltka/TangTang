package com.ssafy.enjoytrip.external;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.util.JsonUtil;

/**
 * 카카오모빌리티 자동차 길찾기 (apis-navi.kakaomobility.com) - 여행 동선을 직선 대신 실제 도로를 따라 그릴 때 씀
 * - 출발지 · 도착지와 경유지 최대 30곳을 한 번에 물어보면, 지점 사이 구간마다 거리 · 시간 · 도로 좌표를 돌려줌
 * - 카카오는 도보 길찾기를 공개하지 않아 자동차 경로만 씀 (걷는 시간은 화면에서 거리로 어림)
 * - 키는 관광지 후기(F119)와 같은 카카오 REST API 키(kakao.rest-key)
 */
@Component
public class KakaoNaviClient {

	private static final String DIRECTIONS_URL = "https://apis-navi.kakaomobility.com/v1/directions";

	/** 한 번에 물어볼 수 있는 지점 수 (출발 + 경유 30 + 도착) */
	public static final int MAX_POINTS = 32;

	private final String restKey;

	public KakaoNaviClient(@Value("${kakao.rest-key:}") String restKey) {
		this.restKey = restKey == null ? "" : restKey.trim();
	}

	public boolean hasKey() {
		return !restKey.isEmpty();
	}

	/** 지점 사이 한 구간: 거리(m) · 시간(초) · 도로 좌표 [위도, 경도] */
	public record Leg(int distance, int duration, List<double[]> path) {
	}

	/**
	 * @param points [위도, 경도] 2 ~ 32곳 (방문 순서)
	 * @return 구간 목록 (points.size() - 1 개). 길을 못 찾으면 null (가까운 두 지점, 도로가 없는 섬 등)
	 * @throws ServiceException 키가 없거나 카카오 API 연결 · 응답 오류
	 */
	public List<Leg> directions(List<double[]> points) {
		if (points.size() < 2 || points.size() > MAX_POINTS) throw new IllegalArgumentException("지점 수: " + points.size());
		if (!hasKey()) throw new ServiceException(503, "카카오 REST API 키가 설정되지 않았습니다.");
		String url = DIRECTIONS_URL + "?origin=" + xy(points.get(0)) + "&destination=" + xy(points.get(points.size() - 1))
				+ "&priority=RECOMMEND&summary=false";
		if (points.size() > 2) {
			url += "&waypoints=" + points.subList(1, points.size() - 1).stream().map(KakaoNaviClient::xy).collect(Collectors.joining("%7C"));
		}
		PublicDataClient.Response res = PublicDataClient.send(url, Map.of("Authorization", "KakaoAK " + restKey));
		if (res.status() != 200) throw new ServiceException(502, "카카오 길찾기 오류 " + res.status());
		return parse(res.body(), points.size() - 1);
	}

	/** 카카오는 x(경도),y(위도) 순서 */
	private static String xy(double[] p) {
		return String.format("%.6f,%.6f", p[1], p[0]);
	}

	/** 응답 해석. 길찾기 실패(result_code != 0)거나 구간 수가 맞지 않으면 null */
	static List<Leg> parse(String json, int expectedLegs) {
		JsonNode route;
		try {
			route = JsonUtil.parse(json).path("routes").path(0);
		} catch (IOException e) {
			throw new ServiceException(502, "카카오 길찾기 응답을 읽지 못했습니다.", e);
		}
		if (route.path("result_code").asInt(-1) != 0) return null;
		JsonNode sections = route.path("sections");
		if (sections.size() != expectedLegs) return null;

		List<Leg> legs = new ArrayList<>();
		for (JsonNode section : sections) {
			List<double[]> path = new ArrayList<>();
			for (JsonNode road : section.path("roads")) {
				JsonNode v = road.path("vertexes");
				for (int i = 0; i + 1 < v.size(); i += 2) {
					double[] p = { v.get(i + 1).asDouble(), v.get(i).asDouble() };
					// 도로가 이어지는 지점은 앞 도로의 끝 좌표와 같으므로 한 번만
					if (!path.isEmpty() && same(path.get(path.size() - 1), p)) continue;
					path.add(p);
				}
			}
			legs.add(new Leg(section.path("distance").asInt(), section.path("duration").asInt(), path));
		}
		return legs;
	}

	private static boolean same(double[] a, double[] b) {
		return a[0] == b[0] && a[1] == b[1];
	}
}
