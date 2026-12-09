package com.ssafy.enjoytrip.model.service;

import java.util.List;

import com.ssafy.enjoytrip.external.KakaoSearchClient.Blog;

/** 관광지 후기 (F119) - 다음 블로그 후기와 카카오맵 장소 페이지 연결 */
public interface ReviewService {

	/** 화면에 보여 줄 블로그 후기 수 */
	int BLOG_COUNT = 3;

	/**
	 * @param blogs        블로그 후기 (키가 없거나 카카오 API 오류면 빈 목록)
	 * @param placeUrl     카카오맵 장소 페이지 (리뷰 · 별점은 여기서 봄). 같은 장소를 못 찾으면 null
	 * @param mapSearchUrl 장소를 못 찾았을 때 쓰는 카카오맵 검색 주소
	 * @param moreUrl      다음 블로그 검색 결과 전체
	 */
	record Reviews(String query, List<Blog> blogs, String placeUrl, String mapSearchUrl, String moreUrl) {
	}

	Reviews getReviews(String contentId);
}
