package com.ssafy.enjoytrip.controller;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.nio.file.Files;
import java.time.LocalDate;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockMultipartHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.HotplaceStorage;
import com.ssafy.enjoytrip.util.JsonUtil;

/** 핫플 API - multipart 등록 · 권한 · 사진 리소스 핸들러, 테스트마다 롤백 (사진은 target/test-upload) */
@SpringBootTest(properties = "upload.dir=target/test-upload")
@AutoConfigureMockMvc
@Transactional
class HotplaceRestControllerTest {

	// PNG 매직 넘버로 시작하는 작은 파일
	private static final byte[] PNG = { (byte) 0x89, 'P', 'N', 'G', 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0 };

	@Autowired
	MockMvc mvc;

	@Autowired
	HotplaceStorage storage;

	private static MockHttpSession loginAs(String id, String role) {
		MockHttpSession session = new MockHttpSession();
		session.setAttribute(SessionConst.LOGIN_USER, MemberDto.builder().memberId(id).memberName(id).role(role).build());
		return session;
	}

	private static MockMultipartHttpServletRequestBuilder registRequest(byte[] photo) {
		return registRequest(photo, "35.15");
	}

	private static MockMultipartHttpServletRequestBuilder registRequest(byte[] photo, String lat) {
		return (MockMultipartHttpServletRequestBuilder) multipart("/api/hotplaces")
				.file(new MockMultipartFile("photo", "photo.png", "image/png", photo))
				.param("name", " 테스트 핫플 ").param("visitDate", LocalDate.now().minusDays(1).toString())
				.param("type", "관광지").param("desc", "설명").param("lat", lat).param("lng", "129.16")
				.param("roadAddr", "부산 해운대구").param("jibunAddr", "")
				.param("writer", "hacker").param("imageFile", "../../evil.jsp"); // 허용하지 않은 필드는 무시
	}

	@Test
	void listIsPublic() throws Exception {
		mvc.perform(get("/api/hotplaces")).andExpect(status().isOk()).andExpect(jsonPath("$").isArray());
	}

	@Test
	@DisplayName("로그인하지 않으면 등록 401")
	void registNeedsLogin() throws Exception {
		mvc.perform(registRequest(PNG)).andExpect(status().isUnauthorized());
	}

	@Test
	@DisplayName("등록 → 201, writer 는 세션 회원, 사진은 UUID 이름으로 저장되고 /hotplace/image/** 로 보임")
	void regist() throws Exception {
		String body = mvc.perform(registRequest(PNG).session(loginAs("ssafy", "user")))
				.andExpect(status().isCreated())
				.andExpect(jsonPath("$.name").value("테스트 핫플"))
				.andExpect(jsonPath("$.writer").value("ssafy"))
				.andExpect(jsonPath("$.imageFile").doesNotExist())
				.andReturn().getResponse().getContentAsString();

		JsonNode json = JsonUtil.parse(body);
		String image = json.get("image").asText();
		assertTrue(image.matches("^/hotplace/image/[0-9a-f-]{36}\\.png$"), image);
		String fileName = image.substring(image.lastIndexOf('/') + 1);
		assertTrue(Files.exists(storage.getDir().resolve(fileName)));

		mvc.perform(get(image)).andExpect(status().isOk()).andExpect(content().contentTypeCompatibleWith("image/png"));
		mvc.perform(get("/hotplace/image/../application.properties")).andExpect(status().is4xxClientError());
	}

	@Test
	@DisplayName("사진이 아닌 파일 · 없는 사진 · 잘못된 좌표 → 400")
	void validation() throws Exception {
		MockHttpSession user = loginAs("ssafy", "user");
		mvc.perform(registRequest("<script>".getBytes()).session(user))
				.andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.message").value("JPG, PNG, GIF, WEBP 사진만 올릴 수 있습니다."));
		mvc.perform(registRequest(new byte[0]).session(user))
				.andExpect(jsonPath("$.message").value("사진을 선택해주세요."));
		mvc.perform(registRequest(PNG, "abc").session(user)).andExpect(status().isBadRequest());
		mvc.perform(registRequest(PNG, "0").session(user))
				.andExpect(jsonPath("$.message").value("지도를 클릭하거나 장소를 검색해 위치를 지정해주세요."));
	}

	@Test
	@DisplayName("남의 핫플 삭제 403, 관리자는 삭제 가능")
	void deletePermission() throws Exception {
		String body = mvc.perform(registRequest(PNG).session(loginAs("ssafy", "user"))).andReturn().getResponse().getContentAsString();
		int id = JsonUtil.parse(body).get("id").asInt();

		mvc.perform(delete("/api/hotplaces/" + id).session(loginAs("travel01", "user"))).andExpect(status().isForbidden());
		mvc.perform(delete("/api/hotplaces/" + id).session(loginAs("admin", "admin")))
				.andExpect(jsonPath("$.deleted").value(true));
		mvc.perform(delete("/api/hotplaces/" + id).session(loginAs("admin", "admin"))).andExpect(status().isNotFound());
	}
}
