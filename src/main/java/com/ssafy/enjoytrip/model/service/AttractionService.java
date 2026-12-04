package com.ssafy.enjoytrip.model.service;

import java.util.List;
import java.util.Map;
import java.util.Set;

import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.AttractionPage;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.RegionDto;

public interface AttractionService {

	/** 콘텐츠 유형 (F102: 관광지·숙박·음식점, F103: 문화시설·공연·여행코스·쇼핑, + 레포츠) */
	Map<String, String> CONTENT_TYPES = Map.of(
			"12", "관광지", "14", "문화시설", "15", "축제공연행사", "25", "여행코스",
			"28", "레포츠", "32", "숙박", "38", "쇼핑", "39", "음식점");
	Set<String> CONTENT_TYPE_IDS = CONTENT_TYPES.keySet();

	int MAX_ITEMS = 300;

	/** 관광사진 갤러리 사진 */
	record GalleryPhoto(String title, String image, String location, String photographer, String month) {
	}

	List<RegionDto> listSido();

	/** 구군 목록 - DB 에 없으면 TourAPI(ldongCode2)에서 받아 저장 */
	List<RegionDto> listGugun(String sidoCode);

	/** 지역별 관광지 (F101~F103) - DB 에서 조회, 처음 조회하는 지역·유형은 TourAPI 에서 수집해 저장 */
	AttractionPage findByRegion(String sidoCode, String gugunCode, String contentTypeId, int maxItems);

	/** 지도 중심 반경 radius(m) 안 관광지, 가까운 순 (TourAPI 위치기반 + 관리자 등록 관광지) */
	AttractionPage findNearby(double lat, double lng, int radius, String contentTypeId, int maxItems);

	/**
	 * 지도 화면 전체에 고르게 퍼진 대표 관광지 (여행계획 · 핫플 지도의 '주변 관광지')
	 * 화면을 cell(m) 크기 칸으로 나눠 칸마다 한 곳 - 관광지 · 문화시설을 먼저, 사진이 있는 곳만
	 */
	AttractionPage findSpread(double swLat, double swLng, double neLat, double neLng, int cell, String contentTypeId);

	/** 반경 안 여행코스 (여행코스는 대부분 지역 코드가 없어 전국 목록을 받아 두고 좌표로 고름) */
	AttractionPage findCoursesNear(double lat, double lng, int radius, int maxItems);

	/** 관광지 이름 검색 - 검색어와 같은 이름 → 검색어로 시작 → 나머지 순 */
	List<AttractionDto> search(String keyword);

	/** 상세 (소개, 홈페이지, 사진들) */
	AttractionDto getDetail(String contentId);

	List<GalleryPhoto> gallery(String keyword, int limit);

	/**
	 * 여행계획에 담을 관광지들을 DB 에서 찾고, 없는 관광지는 TourAPI 상세 조회로 받아 저장합니다.
	 * (trip_plan_place.content_id 는 attraction 을 참조하는 FK) - contentId → 관광지
	 */
	Map<String, AttractionDto> ensureSaved(List<String> contentIds);

	/* ---------- 관광지 일괄 수집 (심화: 전국 관광지 적재) ---------- */

	record CollectResult(String sidoCode, String gugunCode, int totalCount, int saved) {
	}

	/** 지역의 관광지를 TourAPI 에서 모두(maxPages 페이지까지) 받아 DB 에 저장 */
	CollectResult collectRegion(String sidoCode, String gugunCode, String contentTypeId, int maxPages);

	/* ---------- 관리자 관광지 등록 ---------- */

	String registAttraction(AttractionDto attraction, MemberDto admin);

	List<AttractionDto> listAdminAttractions();

	void deleteAttraction(String contentId, MemberDto admin);
}
