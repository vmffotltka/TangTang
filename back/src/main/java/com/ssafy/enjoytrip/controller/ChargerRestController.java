package com.ssafy.enjoytrip.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.model.dto.ChargerStationDto;
import com.ssafy.enjoytrip.model.service.ChargerService;

import lombok.RequiredArgsConstructor;

/**
 * 전기자동차 충전소 API (F114) - 시군구별 충전소 위치와 충전기 상태
 *   GET /api/chargers?sido=&gugun=
 * 여행계획 여행지 주변 충전소는 GET /api/plans/{id}/chargers (PlanRestController)
 */
@RestController
@RequestMapping("/api/chargers")
@RequiredArgsConstructor
public class ChargerRestController {

	private final ChargerService chargerService;

	@GetMapping
	public List<ChargerStationDto> list(@RequestParam(defaultValue = "") String sido, @RequestParam(defaultValue = "") String gugun) {
		return chargerService.listStations(sido.trim(), gugun.trim());
	}
}
