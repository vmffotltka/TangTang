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

/** 뉴스 리포트 API - Job 실행 자체는 NewsReportJobTest, 여기서는 권한 · 입력 검사 */
@SpringBootTest(properties = "batch.news-report.schedule-enabled=false")
@AutoConfigureMockMvc
class NewsReportRestControllerTest {

	@Autowired
	MockMvc mvc;

	@Test
	@DisplayName("목록은 누구나: { running, reports }")
	void list() throws Exception {
		mvc.perform(get("/api/reports")).andExpect(status().isOk())
				.andExpect(jsonPath("$.running").isBoolean())
				.andExpect(jsonPath("$.reports").isArray());
	}

	@Test
	@DisplayName("바로 만들기는 관리자만: 비로그인 401, 일반 회원 403, 미래 기준일 400")
	void runAdminOnly() throws Exception {
		mvc.perform(post("/api/reports/run")).andExpect(status().isUnauthorized());
		mvc.perform(post("/api/reports/run").with(loginAs("ssafy", "user"))).andExpect(status().isForbidden());
		mvc.perform(post("/api/reports/run").param("date", "2999-01-01").with(loginAs("admin", "admin")))
				.andExpect(status().isBadRequest());
	}

	@Test
	@DisplayName("없는 리포트 · PDF 는 404")
	void notFound() throws Exception {
		mvc.perform(get("/api/reports/0")).andExpect(status().isNotFound());
		mvc.perform(get("/api/reports/0/pdf")).andExpect(status().isNotFound());
	}
}
