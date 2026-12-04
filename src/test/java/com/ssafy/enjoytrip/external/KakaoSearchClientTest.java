package com.ssafy.enjoytrip.external;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.external.KakaoSearchClient.Blog;
import com.ssafy.enjoytrip.external.KakaoSearchClient.Place;

/** 카카오 API 응답 해석 (실제 호출 없이 응답 예시로) */
class KakaoSearchClientTest {

	@Test
	@DisplayName("블로그 검색: <b> 강조 태그 · HTML 엔티티를 지우고, 썸네일은 https 로, 링크가 없는 글은 뺌")
	void parseBlogs() {
		List<Blog> blogs = KakaoSearchClient.parseBlogs("""
				{"documents":[
				  {"title":"부산 &#39;<b>해운대</b> 해수욕장&#39; 후기","contents":"바다가 <b>예뻐요</b> &amp; 좋아요",
				   "url":"https://blog.example.com/1","blogname":"여행 일기","thumbnail":"http://search1.kakaocdn.net/a.jpg",
				   "datetime":"2026-08-23T10:00:00.000+09:00"},
				  {"title":"링크 없음","contents":"","url":"","blogname":"","thumbnail":"","datetime":""}
				],"meta":{"total_count":2}}""");
		assertEquals(1, blogs.size());
		Blog b = blogs.get(0);
		assertEquals("부산 '해운대 해수욕장' 후기", b.title());
		assertEquals("바다가 예뻐요 & 좋아요", b.contents());
		assertEquals("https://search1.kakaocdn.net/a.jpg", b.thumbnail());
		assertEquals("https://blog.example.com/1", b.url());
		assertEquals("여행 일기", b.blogName());
	}

	@Test
	@DisplayName("장소 고르기: 이름이 같은 곳(공백 · 괄호 무시) → 한쪽이 다른 쪽을 포함하는 곳 → 없으면 null")
	void pickPlace() {
		Place nearOther = new Place("1", "해운대 블루라인파크", "", "u1");
		Place exact = new Place("2", "해운대 해수욕장", "", "u2");
		Place contains = new Place("3", "해운대해수욕장 관광안내소", "", "u3");

		assertEquals("u2", KakaoSearchClient.pickPlace("해운대해수욕장", List.of(nearOther, contains, exact)).url());
		assertEquals("u3", KakaoSearchClient.pickPlace("해운대해수욕장", List.of(nearOther, contains)).url());
		assertEquals("u2", KakaoSearchClient.pickPlace("해운대 해수욕장 (부산)", List.of(exact)).url());
		assertNull(KakaoSearchClient.pickPlace("경복궁", List.of(nearOther, exact)));
		assertNull(KakaoSearchClient.pickPlace("", List.of(exact)));
	}

	@Test
	@DisplayName("장소 검색 응답: 카카오맵 주소는 https 로")
	void parsePlaces() {
		List<Place> places = KakaoSearchClient.parsePlaces("""
				{"documents":[{"id":"7913306","place_name":"해운대해수욕장","category_name":"여행 > 관광,명소",
				  "place_url":"http://place.map.kakao.com/7913306"}]}""");
		assertEquals("https://place.map.kakao.com/7913306", places.get(0).url());
		assertEquals("해운대해수욕장", places.get(0).name());
	}
}
