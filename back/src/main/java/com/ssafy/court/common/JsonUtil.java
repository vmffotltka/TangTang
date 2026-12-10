package com.ssafy.court.common;

import java.util.List;
import java.util.Map;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;

/** Jackson 공용 ObjectMapper - 판결문 · Tool 결과 · 판례 벡터 JSON 직렬화 */
public final class JsonUtil {

	public static final ObjectMapper MAPPER = new ObjectMapper()
			.registerModule(new JavaTimeModule())
			.disable(SerializationFeature.WRITE_DATES_AS_TIMESTAMPS)
			.disable(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES);

	private JsonUtil() {
	}

	public static String write(Object value) {
		try {
			return MAPPER.writeValueAsString(value);
		} catch (JsonProcessingException e) {
			throw new IllegalArgumentException("JSON 변환 실패", e);
		}
	}

	public static JsonNode tree(String json) {
		try {
			return MAPPER.readTree(stripFence(json));
		} catch (JsonProcessingException e) {
			throw new IllegalArgumentException("JSON 형식이 아닙니다: " + e.getOriginalMessage(), e);
		}
	}

	/**
	 * 응답용: JSON 문자열을 Map · List · 기본형으로 바꿉니다. 비었거나 깨졌으면 fallback.
	 * (응답 직렬화는 Spring Boot 4 의 Jackson 3 가 맡으므로 Jackson 2 JsonNode 를 그대로 넘기면 안 됩니다.)
	 */
	public static Object plain(String json, Object fallback) {
		if (json == null || json.isBlank()) return fallback;
		try {
			return MAPPER.readValue(stripFence(json), Object.class);
		} catch (JsonProcessingException e) {
			return fallback;
		}
	}

	public static <T> T read(String json, Class<T> type) {
		try {
			return MAPPER.readValue(stripFence(json), type);
		} catch (JsonProcessingException e) {
			throw new IllegalArgumentException("JSON 형식이 아닙니다: " + e.getOriginalMessage(), e);
		}
	}

	public static Map<String, Double> readWeights(String json) {
		try {
			return MAPPER.readValue(json, new TypeReference<Map<String, Double>>() {});
		} catch (JsonProcessingException e) {
			return Map.of();
		}
	}

	public static List<String> readStrings(String json) {
		if (json == null || json.isBlank()) return List.of();
		try {
			return MAPPER.readValue(json, new TypeReference<List<String>>() {});
		} catch (JsonProcessingException e) {
			return List.of();
		}
	}

	/** LLM 이 ```json ... ``` 으로 감싸 보내는 경우를 벗겨냅니다. */
	public static String stripFence(String text) {
		if (text == null) return "";
		String s = text.strip();
		if (s.startsWith("```")) {
			s = s.replaceFirst("^```(?:json)?\\s*", "").replaceFirst("\\s*```$", "");
		}
		return s;
	}
}
