package com.ssafy.enjoytrip.controller;

import java.util.ArrayList;
import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.service.RouteService;

import lombok.RequiredArgsConstructor;

/**
 * 여행 동선 API
 *   GET /api/routes?points=위도,경도;위도,경도;...   방문 순서대로 도로를 따라가는 경로
 *       → { distance, duration, road, legs: [{ distance, duration, road, path: [[위도, 경도], ...] }] }
 *   길찾기를 못 한 구간은 road=false 인 직선 (키가 없거나 카카오 API 오류여도 200)
 */
@RestController
@RequestMapping("/api/routes")
@RequiredArgsConstructor
public class RouteRestController {

	private final RouteService routeService;

	@GetMapping
	public RouteService.Route route(@RequestParam(defaultValue = "") String points) {
		return routeService.getRoute(parsePoints(points));
	}

	static List<double[]> parsePoints(String text) {
		List<double[]> points = new ArrayList<>();
		for (String part : text.split(";")) {
			if (part.isBlank()) continue;
			String[] latLng = part.split(",");
			try {
				if (latLng.length != 2) throw new NumberFormatException();
				points.add(new double[] { Double.parseDouble(latLng[0].trim()), Double.parseDouble(latLng[1].trim()) });
			} catch (NumberFormatException e) {
				throw ServiceException.badRequest("points 는 '위도,경도;위도,경도' 형식이어야 합니다.");
			}
			if (points.size() > RouteService.MAX_POINTS) break; // 개수 검사는 서비스에서
		}
		return points;
	}
}
