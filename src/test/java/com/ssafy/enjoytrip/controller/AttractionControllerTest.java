package com.ssafy.enjoytrip.controller;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import static com.ssafy.enjoytrip.auth.TestLogin.loginAs;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.request.RequestPostProcessor;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dao.AttractionDao;

/**
 * 관광지 · 지역 API 와 관리자 관광지 등록 API (TourAPI 를 부르지 않는 경로만), 테스트마다 롤백
 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class AttractionControllerTest {

	@Autowired
	MockMvc mvc;

	@Autowired
	AttractionDao attractionDao;


	private static MockHttpServletRequestBuilder registRequest() {
		return post("/api/attractions").contentType(MediaType.APPLICATION_JSON).content("""
				{"title":"테스트 관리자 관광지","contentTypeId":"12","sido":"26","gugun":"350","lat":35.16,"lng":129.16,
				 "homepage":"https://example.com"}""");
	}

	@Test
	@DisplayName("지역 API: 시도 목록 · 구군 목록 { code, name }")
	void regions() throws Exception {
		mvc.perform(get("/api/regions")).andExpect(status().isOk())
				.andExpect(jsonPath("$[0].code").value("11")).andExpect(jsonPath("$[0].name").value("서울"));
		mvc.perform(get("/api/regions/26/guguns")).andExpect(jsonPath("$[?(@.code == '350')].name").value("해운대구"));
		mvc.perform(get("/api/regions/99/guguns")).andExpect(status().isBadRequest());
	}

	@Test
	@DisplayName("관광지 API 입력 검사 → 400 { message }")
	void validation() throws Exception {
		mvc.perform(get("/api/attractions").param("sido", "99")).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.message").value("시도를 선택해주세요."));
		mvc.perform(get("/api/attractions").param("sido", "26").param("type", "77"))
				.andExpect(jsonPath("$.message").value("콘텐츠 유형이 올바르지 않습니다."));
		mvc.perform(get("/api/attractions/nearby").param("lat", "0").param("lng", "0")).andExpect(status().isBadRequest());
		mvc.perform(get("/api/attractions/search")).andExpect(jsonPath("$.message").value("검색어를 입력하세요."));
		mvc.perform(get("/api/attractions/abc")).andExpect(status().isNotFound()); // 번호 형식이 아니면 매핑 안 됨
	}

	@Test
	@DisplayName("관리자 등록 201 → 관리자 목록 → 상세 API(DB) → 삭제, JSON 에 DB 저장용 필드는 없음")
	void adminRegistAndDetail() throws Exception {
		RequestPostProcessor admin = loginAs("admin", "admin");
		mvc.perform(registRequest().with(admin)).andExpect(status().isCreated())
				.andExpect(jsonPath("$.contentId").value(org.hamcrest.Matchers.startsWith("A")));
		String contentId = attractionDao.listAdmin().getFirst().getContentId();
		assertTrue(contentId.startsWith("A"));
		mvc.perform(get("/api/attractions/admin").with(admin)).andExpect(status().isOk())
				.andExpect(jsonPath("$[0].contentId").value(contentId));

		mvc.perform(get("/api/attractions/" + contentId)).andExpect(status().isOk())
				.andExpect(jsonPath("$.title").value("테스트 관리자 관광지"))
				.andExpect(jsonPath("$.homepage").value("https://example.com"))
				.andExpect(jsonPath("$.images").isArray())
				.andExpect(jsonPath("$.sidoCode").doesNotExist())
				.andExpect(jsonPath("$.source").doesNotExist());

		mvc.perform(delete("/api/attractions/" + contentId).with(admin)).andExpect(status().isOk());
		mvc.perform(get("/api/attractions/" + contentId)).andExpect(status().isNotFound());
	}

	@Test
	@DisplayName("관리자만: 비로그인 401, 일반 회원 403 (등록 · 목록 · 삭제), 위치 없으면 400")
	void adminOnly() throws Exception {
		mvc.perform(registRequest()).andExpect(status().isUnauthorized());
		mvc.perform(registRequest().with(loginAs("ssafy", "user"))).andExpect(status().isForbidden());
		mvc.perform(get("/api/attractions/admin")).andExpect(status().isUnauthorized());
		mvc.perform(get("/api/attractions/admin").with(loginAs("ssafy", "user"))).andExpect(status().isForbidden());
		mvc.perform(delete("/api/attractions/A1").with(loginAs("ssafy", "user"))).andExpect(status().isForbidden());
		mvc.perform(post("/api/attractions").contentType(MediaType.APPLICATION_JSON).content("{\"title\":\"x\",\"contentTypeId\":\"12\",\"sido\":\"26\"}")
				.with(loginAs("admin", "admin"))).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.message").value("지도를 클릭해 관광지 위치를 지정하세요."));
	}

	@Test
	@DisplayName("여행계획에 담긴 관광지는 삭제하지 않고 이유를 알림 (409 { message })")
	void deleteInUse() throws Exception {
		mvc.perform(delete("/api/attractions/126081").with(loginAs("admin", "admin")))
				.andExpect(status().isConflict())
				.andExpect(jsonPath("$.message").value(org.hamcrest.Matchers.containsString("삭제할 수 없습니다")));
	}
}
