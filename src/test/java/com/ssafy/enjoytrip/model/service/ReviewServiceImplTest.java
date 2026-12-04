package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.anyDouble;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.KakaoSearchClient;
import com.ssafy.enjoytrip.external.KakaoSearchClient.Blog;
import com.ssafy.enjoytrip.external.KakaoSearchClient.Place;
import com.ssafy.enjoytrip.model.dto.AttractionDto;

/** 관광지 후기 (F119) - 카카오 API 는 가짜로 */
class ReviewServiceImplTest {

	AttractionService attractions = mock(AttractionService.class);
	KakaoSearchClient kakao = mock(KakaoSearchClient.class);
	ReviewServiceImpl service = new ReviewServiceImpl(attractions, kakao);

	@BeforeEach
	void attraction() {
		AttractionDto a = new AttractionDto();
		a.setContentId("126081");
		a.setTitle("해운대해수욕장");
		a.setLat(35.1587);
		a.setLng(129.1603);
		when(attractions.getDetail("126081")).thenReturn(a);
	}

	@Test
	@DisplayName("키가 있으면 '이름 후기' 블로그 글과 근처 같은 이름 장소의 카카오맵 주소, 같은 관광지는 캐시")
	void blogsAndPlace() {
		when(kakao.hasKey()).thenReturn(true);
		when(kakao.searchBlogs("해운대해수욕장 후기", ReviewService.BLOG_COUNT))
				.thenReturn(List.of(new Blog("제목", "요약", "https://blog/1", "블로그", "", "2026-08-23")));
		when(kakao.findPlace("해운대해수욕장", 35.1587, 129.1603, ReviewServiceImpl.PLACE_RADIUS))
				.thenReturn(new Place("7913306", "해운대해수욕장", "", "https://place.map.kakao.com/7913306"));

		ReviewService.Reviews r = service.getReviews("126081");
		assertEquals(1, r.blogs().size());
		assertEquals("https://place.map.kakao.com/7913306", r.placeUrl());
		assertEquals("https://search.daum.net/search?w=blog&q=%ED%95%B4%EC%9A%B4%EB%8C%80%ED%95%B4%EC%88%98%EC%9A%95%EC%9E%A5%20%ED%9B%84%EA%B8%B0",
				r.moreUrl()); // 공백은 %20

		service.getReviews("126081");
		verify(kakao, times(1)).searchBlogs(anyString(), anyInt());
	}

	@Test
	@DisplayName("키가 없으면 카카오를 부르지 않고 카카오맵 · 블로그 검색 링크만")
	void noKey() {
		when(kakao.hasKey()).thenReturn(false);
		ReviewService.Reviews r = service.getReviews("126081");
		assertTrue(r.blogs().isEmpty());
		assertNull(r.placeUrl());
		assertTrue(r.mapSearchUrl().startsWith("https://map.kakao.com/?q="));
		verify(kakao, never()).searchBlogs(anyString(), anyInt());
	}

	@Test
	@DisplayName("카카오 API 오류면 링크만 돌려주고(상세 창은 그대로), 실패는 캐시하지 않아 다음에 다시 시도")
	void failureIsNotCached() {
		when(kakao.hasKey()).thenReturn(true);
		when(kakao.searchBlogs(anyString(), anyInt())).thenThrow(new ServiceException(502, "카카오 오류"));

		ReviewService.Reviews r = service.getReviews("126081");
		assertTrue(r.blogs().isEmpty());
		service.getReviews("126081");
		verify(kakao, times(2)).searchBlogs(anyString(), anyInt());
		verify(kakao, never()).findPlace(anyString(), anyDouble(), anyDouble(), anyInt());
	}
}
