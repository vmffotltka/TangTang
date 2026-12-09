package com.ssafy.court.external;

import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.core.json.JsonReadFeature;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.json.JsonMapper;

import lombok.extern.slf4j.Slf4j;

/**
 * 통계청 KOSIS 공유서비스 Open API (F29, NF11) - 통계표 통합검색.
 * 쟁점 키워드로 관련 통계표를 찾아 통계표명 · 작성기관 · 수록기간(기준 시점) · 링크를 돌려줍니다.
 * 판결문에는 이 값을 그대로 출처로 인용합니다. 키가 없거나 호출이 실패하면 빈 목록 (지어내지 않음).
 */
@Slf4j
@Component
public class KosisClient {

	public record StatTable(String title, String org, String period, String url, String keyword) {
	}

	private static final JsonMapper LENIENT = JsonMapper.builder()
			.enable(JsonReadFeature.ALLOW_UNQUOTED_FIELD_NAMES, JsonReadFeature.ALLOW_SINGLE_QUOTES).build();

	private final String apiKey;
	private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

	public KosisClient(@Value("${kosis.api-key:}") String apiKey) {
		this.apiKey = apiKey == null ? "" : apiKey.strip();
	}

	public boolean isConfigured() {
		return !apiKey.isEmpty();
	}

	public List<StatTable> search(String keyword, int count) {
		List<StatTable> result = new ArrayList<>();
		if (!isConfigured() || keyword == null || keyword.isBlank()) return result;
		String url = "https://kosis.kr/openapi/statisticsSearch.do?method=getList&apiKey=" + enc(apiKey)
				+ "&searchNm=" + enc(keyword) + "&sort=RANK&startCount=1&resultCount=" + count
				+ "&resultFormat=json&format=json&jsonVD=Y";
		try {
			HttpResponse<String> res = http.send(HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(8)).GET().build(),
					HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
			JsonNode root = LENIENT.readTree(res.body());
			if (!root.isArray()) {
				log.warn("[KOSIS] 검색 결과 없음 또는 오류: {}", res.body().length() > 200 ? res.body().substring(0, 200) : res.body());
				return result;
			}
			for (JsonNode n : root) {
				String start = n.path("STRT_PRD_DE").asText("");
				String end = n.path("END_PRD_DE").asText("");
				String link = n.path("LINK_URL").asText("");
				if (link.isEmpty()) {
					link = "https://kosis.kr/statHtml/statHtml.do?orgId=" + n.path("ORG_ID").asText() + "&tblId=" + n.path("TBL_ID").asText();
				}
				result.add(new StatTable(n.path("TBL_NM").asText(), n.path("ORG_NM").asText("통계청"),
						start.isEmpty() && end.isEmpty() ? "" : start + "~" + end, link, keyword));
			}
		} catch (Exception e) {
			log.warn("[KOSIS] 호출 실패: {}", e.toString());
		}
		return result;
	}

	private static String enc(String s) {
		return URLEncoder.encode(s, StandardCharsets.UTF_8);
	}

	public static Map<String, Object> toMap(StatTable t) {
		return Map.of("source", "통계청 KOSIS", "table", t.title(), "org", t.org(), "period", t.period(), "url", t.url(), "keyword", t.keyword());
	}
}
