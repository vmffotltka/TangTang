package com.ssafy.enjoytrip.controller;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.request;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dao.AttractionDao;
import com.ssafy.enjoytrip.model.dto.MemberDto;

/**
 * 관광지 · 지역 API 와 관리자 관광지 등록 (TourAPI 를 부르지 않는 경로만), 테스트마다 롤백
 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class AttractionControllerTest {

	@Autowired
	MockMvc mvc;

	@Autowired
	AttractionDao attractionDao;

	private static MockHttpSession loginAs(String id, String role) {
		MockHttpSession session = new MockHttpSession();
		session.setAttribute(SessionConst.LOGIN_USER, MemberDto.builder().memberId(id).memberName(id).role(role).build());
		return session;
	}

	private static MockHttpServletRequestBuilder registRequest() {
		return post("/attraction/regist").param("title", "테스트 관리자 관광지").param("contentTypeId", "12")
				.param("sido", "26").param("gugun", "350").param("lat", "35.16").param("lng", "129.16")
				.param("homepage", "https://example.com");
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
	@DisplayName("관리자 등록 → 상세 API(DB) → 삭제, JSON 에 DB 저장용 필드는 없음")
	void adminRegistAndDetail() throws Exception {
		MockHttpSession admin = loginAs("admin", "admin");
		mvc.perform(registRequest().session(admin)).andExpect(redirectedUrl("/attraction/regist"));
		String contentId = attractionDao.listAdmin().getFirst().getContentId();
		assertTrue(contentId.startsWith("A"));

		mvc.perform(get("/api/attractions/" + contentId)).andExpect(status().isOk())
				.andExpect(jsonPath("$.title").value("테스트 관리자 관광지"))
				.andExpect(jsonPath("$.homepage").value("https://example.com"))
				.andExpect(jsonPath("$.images").isArray())
				.andExpect(jsonPath("$.sidoCode").doesNotExist())
				.andExpect(jsonPath("$.source").doesNotExist());

		mvc.perform(post("/attraction/delete").param("contentId", contentId).session(admin))
				.andExpect(request().sessionAttribute(SessionConst.FLASH, "삭제되었습니다."));
		mvc.perform(get("/api/attractions/" + contentId)).andExpect(status().isNotFound());
	}

	@Test
	@DisplayName("일반 회원은 등록 403, 등록 화면은 알림 후 관광지 화면으로")
	void adminOnly() throws Exception {
		mvc.perform(registRequest().session(loginAs("ssafy", "user"))).andExpect(status().isForbidden());
		mvc.perform(get("/attraction/regist").session(loginAs("ssafy", "user"))).andExpect(redirectedUrl("/attraction"));
	}

	@Test
	@DisplayName("여행계획에 담긴 관광지는 삭제하지 않고 이유를 알림 (409 → 알림)")
	void deleteInUse() throws Exception {
		mvc.perform(post("/attraction/delete").param("contentId", "126081").session(loginAs("admin", "admin")))
				.andExpect(redirectedUrl("/attraction/regist"))
				.andExpect(request().sessionAttribute(SessionConst.FLASH, org.hamcrest.Matchers.containsString("삭제할 수 없습니다")));
	}
}
