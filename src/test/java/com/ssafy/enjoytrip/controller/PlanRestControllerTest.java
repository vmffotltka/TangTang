package com.ssafy.enjoytrip.controller;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dto.MemberDto;

/** 여행계획 REST API - 로그인 · 권한 · 검증 · JSON 형식, 테스트마다 롤백 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class PlanRestControllerTest {

	@Autowired
	MockMvc mvc;

	private static MockHttpSession loginAs(String id) {
		MockHttpSession session = new MockHttpSession();
		session.setAttribute(SessionConst.LOGIN_USER, MemberDto.builder().memberId(id).memberName(id).role("user").build());
		return session;
	}

	// plan.js 가 보내는 형식 - 여행지에 화면용 필드(title, lat ...)와 서버가 모르는 필드(extra)도 섞여 옴
	private static final String PLAN_JSON = """
			{ "id": null, "title": "  MockMvc 계획  ", "startDate": "2026-12-01", "endDate": "2026-12-02",
			  "budget": 1000, "memo": "메모",
			  "places": [
			    { "contentId": "126081", "title": "해운대", "lat": 35.1, "lng": 129.1, "day": 1, "extra": "x" },
			    { "contentId": "126078", "day": 9 }
			  ] }
			""";

	@Test
	@DisplayName("로그인하지 않으면 401 JSON")
	void needsLogin() throws Exception {
		mvc.perform(get("/api/plans"))
				.andExpect(status().isUnauthorized())
				.andExpect(jsonPath("$.message").value("로그인이 필요합니다."));
	}

	@Test
	void list() throws Exception {
		mvc.perform(get("/api/plans").session(loginAs("ssafy")))
				.andExpect(status().isOk())
				.andExpect(header().string("Cache-Control", "no-store"))
				.andExpect(jsonPath("$[0].writer").value("ssafy"))
				.andExpect(jsonPath("$[0].places").isArray());
	}

	@Test
	@DisplayName("POST → 201 { plan, created: true }, 제목 공백 정리 · 일차는 기간 안으로 · 거리는 서버가 계산")
	void create() throws Exception {
		mvc.perform(post("/api/plans").session(loginAs("ssafy")).contentType(MediaType.APPLICATION_JSON).content(PLAN_JSON))
				.andExpect(status().isCreated())
				.andExpect(jsonPath("$.created").value(true))
				.andExpect(jsonPath("$.plan.id").isNumber())
				.andExpect(jsonPath("$.plan.title").value("MockMvc 계획"))
				.andExpect(jsonPath("$.plan.places.length()").value(2))
				.andExpect(jsonPath("$.plan.places[1].day").value(2))
				.andExpect(jsonPath("$.plan.totalDistance").isNumber())
				.andExpect(jsonPath("$.plan.updatedAt").isString());
	}

	@Test
	@DisplayName("남의 계획 조회 · 수정 · 삭제는 403, 없는 계획은 404")
	void permission() throws Exception {
		// 1번 계획은 ssafy 의 계획
		mvc.perform(get("/api/plans/1").session(loginAs("travel01"))).andExpect(status().isForbidden());
		mvc.perform(put("/api/plans/1").session(loginAs("travel01")).contentType(MediaType.APPLICATION_JSON).content(PLAN_JSON))
				.andExpect(status().isForbidden());
		mvc.perform(delete("/api/plans/1").session(loginAs("travel01"))).andExpect(status().isForbidden());
		mvc.perform(get("/api/plans/999999").session(loginAs("ssafy"))).andExpect(status().isNotFound());
	}

	@Test
	@DisplayName("PUT → { created: false }, DELETE → { deleted: true }")
	void updateAndDelete() throws Exception {
		mvc.perform(put("/api/plans/1").session(loginAs("ssafy")).contentType(MediaType.APPLICATION_JSON).content(PLAN_JSON))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.created").value(false))
				.andExpect(jsonPath("$.plan.id").value(1))
				.andExpect(jsonPath("$.plan.places.length()").value(2));
		mvc.perform(delete("/api/plans/1").session(loginAs("ssafy")))
				.andExpect(jsonPath("$.deleted").value(true));
		mvc.perform(get("/api/plans/1").session(loginAs("ssafy"))).andExpect(status().isNotFound());
	}

	@Test
	@DisplayName("검증 실패 · 깨진 JSON → 400 { message }")
	void validation() throws Exception {
		mvc.perform(post("/api/plans").session(loginAs("ssafy")).contentType(MediaType.APPLICATION_JSON)
				.content(PLAN_JSON.replace("2026-12-02", "2026-11-01")))
				.andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.message").value("도착일은 출발일 이후여야 합니다."));
		mvc.perform(post("/api/plans").session(loginAs("ssafy")).contentType(MediaType.APPLICATION_JSON).content("{ broken"))
				.andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.message").exists());
	}
}
