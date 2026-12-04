package com.ssafy.enjoytrip.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.AttractionPage;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.AttractionService;
import com.ssafy.enjoytrip.model.service.ReviewService;

import lombok.RequiredArgsConstructor;

/**
 * 관광지 API (F101 ~ F103, F112) - 목록은 { items, totalCount, isTruncated, skipped }
 *   GET /api/attractions?sido=&gugun=&type=&max=               지역별 (DB, 처음 보는 지역은 TourAPI 수집)
 *   GET /api/attractions/nearby?lat=&lng=&radius=&type=&max=    지도 중심 반경 안
 *   GET /api/attractions/spread?swLat=&swLng=&neLat=&neLng=&cell=&type=   지도 화면에 고르게 퍼진 대표 관광지 (칸마다 한 곳)
 *   GET /api/attractions/courses?lat=&lng=&radius=&max=         반경 안 여행코스
 *   GET /api/attractions/search?keyword=                        이름 검색
 *   GET /api/attractions/gallery?keyword=&limit=                관광공사 추천 사진
 *   GET /api/attractions/{contentId}                            상세 (소개 · 홈페이지 · 사진)
 *   GET /api/attractions/{contentId}/reviews                    후기 (다음 블로그 후기 · 카카오맵 장소 링크, F119)
 * 관리자 관광지 등록 (F115)
 *   GET    /api/attractions/admin                               관리자가 등록한 관광지 목록
 *   POST   /api/attractions                                     등록 → 201 { contentId }
 *   DELETE /api/attractions/{contentId}                         삭제 (여행계획에 담긴 곳은 409)
 */
@RestController
@RequestMapping("/api/attractions")
@RequiredArgsConstructor
public class AttractionRestController {

	private final AttractionService attractionService;
	private final ReviewService reviewService;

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

	@GetMapping("/spread")
	public AttractionPage spread(@RequestParam double swLat, @RequestParam double swLng, @RequestParam double neLat,
			@RequestParam double neLng, @RequestParam(defaultValue = "400") int cell, @RequestParam(defaultValue = "") String type) {
		return attractionService.findSpread(swLat, swLng, neLat, neLng, cell, type.trim());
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

	/** 후기 (F119) - 카카오 API 가 실패해도 200 (빈 후기 + 검색 링크) */
	@GetMapping("/{contentId:A?\\d{1,15}}/reviews")
	public ReviewService.Reviews reviews(@PathVariable String contentId) {
		return reviewService.getReviews(contentId);
	}

	/* ---------- 관리자 관광지 등록 ---------- */

	public record AttractionRequest(String title, String contentTypeId, String sido, String gugun, String addr, String tel,
			String image, String homepage, String overview, Double lat, Double lng) {
	}

	public record RegistResponse(String contentId, String message) {
	}

	@GetMapping("/admin")
	public List<AttractionDto> adminList(@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		if (user == null) throw ServiceException.unauthorized();
		if (!user.isAdmin()) throw ServiceException.forbidden("관리자만 볼 수 있습니다.");
		return attractionService.listAdminAttractions();
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	public RegistResponse regist(@RequestBody AttractionRequest request,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		if (request.lat() == null || request.lng() == null) throw ServiceException.badRequest("지도를 클릭해 관광지 위치를 지정하세요.");
		AttractionDto a = new AttractionDto();
		a.setTitle(request.title());
		a.setContentTypeId(trim(request.contentTypeId()));
		a.setSidoCode(trim(request.sido()));
		a.setGugunCode(trim(request.gugun()));
		a.setAddr(request.addr());
		a.setTel(request.tel());
		a.setImage(request.image());
		a.setHomepage(request.homepage());
		a.setOverview(request.overview());
		a.setLat(request.lat());
		a.setLng(request.lng());
		String contentId = attractionService.registAttraction(a, user);
		return new RegistResponse(contentId, "관광지 '" + a.getTitle() + "'을(를) 등록했습니다. (번호 " + contentId + ")");
	}

	@DeleteMapping("/{contentId:A?\\d{1,15}}")
	public void delete(@PathVariable String contentId,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		attractionService.deleteAttraction(contentId, user);
	}

	private static String trim(String value) {
		return value == null ? "" : value.trim();
	}
}
