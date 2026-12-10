package com.ssafy.court.external;

import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.jsoup.Jsoup;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.common.JsonUtil;

import lombok.extern.slf4j.Slf4j;

/** 사실관계 확인용 외부 검색 (판사 webSearch Tool) - NAVER 검색 API (웹문서). 키가 없으면 빈 목록. */
@Slf4j
@Component
public class WebSearchClient {

	private final String clientId;
	private final String clientSecret;
	private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

	public WebSearchClient(@Value("${naver.client-id:}") String clientId, @Value("${naver.client-secret:}") String clientSecret) {
		this.clientId = clientId == null ? "" : clientId.strip();
		this.clientSecret = clientSecret == null ? "" : clientSecret.strip();
	}

	public boolean isConfigured() {
		return !clientId.isEmpty() && !clientSecret.isEmpty();
	}

	public List<Map<String, Object>> search(String query, int count) {
		List<Map<String, Object>> result = new ArrayList<>();
		if (!isConfigured() || query == null || query.isBlank()) return result;
		try {
			HttpRequest req = HttpRequest.newBuilder(URI.create("https://openapi.naver.com/v1/search/webkr.json?display=" + count
					+ "&query=" + URLEncoder.encode(query, StandardCharsets.UTF_8)))
					.header("X-Naver-Client-Id", clientId).header("X-Naver-Client-Secret", clientSecret)
					.timeout(Duration.ofSeconds(8)).GET().build();
			JsonNode root = JsonUtil.tree(http.send(req, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8)).body());
			for (JsonNode item : root.path("items")) {
				Map<String, Object> m = new LinkedHashMap<>();
				m.put("title", Jsoup.parse(item.path("title").asText()).text());
				m.put("snippet", Jsoup.parse(item.path("description").asText()).text());
				m.put("url", item.path("link").asText());
				result.add(m);
			}
		} catch (Exception e) {
			log.warn("[검색] 호출 실패: {}", e.toString());
		}
		return result;
	}
}
