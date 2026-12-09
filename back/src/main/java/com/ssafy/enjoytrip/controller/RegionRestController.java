package com.ssafy.enjoytrip.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.model.dto.RegionDto;
import com.ssafy.enjoytrip.model.service.AttractionService;

import lombok.RequiredArgsConstructor;

/**
 * 지역 (sido / gugun) API - 화면의 시도·구군 선택 상자 { code, name }
 *   GET /api/regions                     시도 목록
 *   GET /api/regions/{sidoCode}/guguns   구군 목록 (DB 에 없으면 TourAPI 에서 받아 저장)
 */
@RestController
@RequestMapping("/api/regions")
@RequiredArgsConstructor
public class RegionRestController {

	private final AttractionService attractionService;

	@GetMapping
	public List<RegionDto> sido() {
		return attractionService.listSido();
	}

	@GetMapping("/{sidoCode}/guguns")
	public List<RegionDto> gugun(@PathVariable String sidoCode) {
		return attractionService.listGugun(sidoCode);
	}
}
