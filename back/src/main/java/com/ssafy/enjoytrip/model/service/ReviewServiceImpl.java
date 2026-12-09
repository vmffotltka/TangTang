package com.ssafy.enjoytrip.model.service;

import java.time.Duration;
import java.util.List;

import org.springframework.stereotype.Service;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.KakaoSearchClient;
import com.ssafy.enjoytrip.external.KakaoSearchClient.Blog;
import com.ssafy.enjoytrip.external.KakaoSearchClient.Place;
import com.ssafy.enjoytrip.external.PublicDataClient;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.util.TtlCache;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 관광지 후기 (F119)
 * - 관광지 이름(DB · TourAPI 상세)으로 "이름 후기" 블로그 글을 찾고, 좌표 근처의 같은 이름 장소로 카카오맵 페이지를 잇습니다.
 * - 같은 관광지는 6시간 동안 다시 부르지 않습니다. (카카오 API 호출 수 절약, 상세 창을 다시 열어도 바로 보임)
 * - 카카오 API 가 실패해도 상세 창 전체가 실패하지 않도록 빈 후기 + 검색 링크로 돌려줍니다. (실패한 결과는 캐시하지 않음)
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ReviewServiceImpl implements ReviewService {

	/** 이름이 같은 카카오맵 장소를 찾는 반경 (m) */
	static final int PLACE_RADIUS = 1000;

	private final AttractionService attractionService;
	private final KakaoSearchClient kakao;
	private final TtlCache<String, Reviews> cache = new TtlCache<>(Duration.ofHours(6), 500);

	@Override
	public Reviews getReviews(String contentId) {
		AttractionDto attraction = attractionService.getDetail(contentId); // 번호 검사 · 404 도 여기서
		try {
			return cache.get(contentId, () -> load(attraction));
		} catch (ServiceException e) {
			// 실패한 결과는 캐시하지 않음 (다음에 다시 시도), 화면에는 검색 링크만
			log.warn("관광지 후기 조회 실패 ({}): {}", contentId, e.getMessage());
			return links(attraction);
		}
	}

	private static Reviews links(AttractionDto a) {
		String name = a.getTitle() == null ? "" : a.getTitle().trim();
		String query = name + " 후기";
		return new Reviews(query, List.of(), null, "https://map.kakao.com/?q=" + encode(name),
				"https://search.daum.net/search?w=blog&q=" + encode(query));
	}

	/** 주소창용: 공백은 + 대신 %20 (카카오맵 검색어에 + 가 그대로 남지 않도록) */
	private static String encode(String value) {
		return PublicDataClient.encode(value).replace("+", "%20");
	}

	private Reviews load(AttractionDto a) {
		Reviews links = links(a);
		String name = a.getTitle() == null ? "" : a.getTitle().trim();
		if (!kakao.hasKey() || name.isEmpty()) return links;

		List<Blog> blogs = kakao.searchBlogs(links.query(), BLOG_COUNT);
		Place place = a.getLat() != 0 && a.getLng() != 0 ? kakao.findPlace(name, a.getLat(), a.getLng(), PLACE_RADIUS) : null;
		return new Reviews(links.query(), blogs, place == null ? null : place.url(), links.mapSearchUrl(), links.moreUrl());
	}
}
