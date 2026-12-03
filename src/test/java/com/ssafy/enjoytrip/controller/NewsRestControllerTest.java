package com.ssafy.enjoytrip.controller;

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
import org.springframework.test.web.servlet.MockMvc;

/** 관광지 뉴스 API (F106) - 수집(크롤링)은 외부 사이트를 부르므로 권한 검사만 */
@SpringBootTest
@AutoConfigureMockMvc
class NewsRestControllerTest {

	@Autowired
	MockMvc mvc;

	@Test
	@DisplayName("뉴스 목록은 누구나: { regions, news, lastCollectedAt }, 지역 필터")
	void list() throws Exception {
		mvc.perform(get("/api/news")).andExpect(status().isOk())
				.andExpect(jsonPath("$.regions").isArray())
				.andExpect(jsonPath("$.news").isArray())
				.andExpect(jsonPath("$.lastCollectedAt").isString());
		mvc.perform(get("/api/news").param("region", "부산")).andExpect(status().isOk())
				.andExpect(jsonPath("$.news[?(@.region != '부산')]").isEmpty());
	}

	@Test
	@DisplayName("뉴스 수집은 관리자만: 비로그인 401, 일반 회원 403")
	void collectAdminOnly() throws Exception {
		mvc.perform(post("/api/news/collect")).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/news/collect").with(loginAs("ssafy", "user"))).andExpect(status().isForbidden());
	}
}
