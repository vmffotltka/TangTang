package com.ssafy.enjoytrip.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.AttractionPage;
import com.ssafy.enjoytrip.model.service.AttractionService;

import lombok.RequiredArgsConstructor;

/**
 * 관광지 API (F101 ~ F103, F112) - 목록은 { items, totalCount, isTruncated, skipped }
 *   GET /api/attractions?sido=&gugun=&type=&max=               지역별 (DB, 처음 보는 지역은 TourAPI 수집)
 *   GET /api/attractions/nearby?lat=&lng=&radius=&type=&max=    지도 중심 반경 안
 *   GET /api/attractions/courses?lat=&lng=&radius=&max=         반경 안 여행코스
 *   GET /api/attractions/search?keyword=                        이름 검색
 *   GET /api/attractions/gallery?keyword=&limit=                관광공사 추천 사진
 *   GET /api/attractions/{contentId}                            상세 (소개 · 홈페이지 · 사진)
 */
@RestController
@RequestMapping("/api/attractions")
@RequiredArgsConstructor
public class AttractionRestController {

	private final AttractionService attractionService;

	@GetMapping
	public AttractionPage byRegion(@RequestParam(defaultValue = "") String sido, @RequestParam(defaultValue = "") String gugun,
			@RequestParam(defaultValue = "") String type, @RequestParam(defaultValue = "" + AttractionService.MAX_ITEMS) int max) {
		return attractionService.findByRegion(sido.trim(), gugun.trim(), type.trim(), max);
	}

	@GetMapping("/nearby")
	public AttractionPage nearby(@RequestParam double lat, @RequestParam double lng, @RequestParam(defaultValue = "3000") int radius,
			@RequestParam(defaultValue = "") String type, @RequestParam(defaultValue = "" + AttractionService.MAX_ITEMS) int max) {
		return attractionService.findNearby(lat, lng, radius, type.trim(), max);
	}

	@GetMapping("/courses")
	public AttractionPage courses(@RequestParam double lat, @RequestParam double lng,
			@RequestParam(defaultValue = "20000") int radius, @RequestParam(defaultValue = "100") int max) {
		return attractionService.findCoursesNear(lat, lng, radius, max);
	}

	@GetMapping("/search")
	public List<AttractionDto> search(@RequestParam(defaultValue = "") String keyword) {
		return attractionService.search(keyword);
	}

	@GetMapping("/gallery")
	public List<AttractionService.GalleryPhoto> gallery(@RequestParam(defaultValue = "") String keyword,
			@RequestParam(defaultValue = "8") int limit) {
		return attractionService.gallery(keyword, limit);
	}

	/** 관광지 번호: TourAPI 숫자 또는 관리자 등록 A + 숫자 */
	@GetMapping("/{contentId:A?\\d{1,15}}")
	public AttractionDto detail(@PathVariable String contentId) {
		return attractionService.getDetail(contentId);
	}
}
