package com.ssafy.enjoytrip.util;

import java.io.IOException;

import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

/**
 * 공공데이터 API 응답(JSON) 파싱 (Jackson)
 * 컨트롤러의 JSON 요청·응답 변환은 Spring MVC(@RestController, @RequestBody)가 합니다.
 */
public final class JsonUtil {

	public static final ObjectMapper MAPPER = new ObjectMapper()
			.configure(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES, false);

	private JsonUtil() {
	}

	public static JsonNode parse(String text) throws IOException {
		return MAPPER.readTree(text);
	}
}
