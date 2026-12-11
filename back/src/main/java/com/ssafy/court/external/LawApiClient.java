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

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.common.JsonUtil;

import lombok.extern.slf4j.Slf4j;

/**
 * 국가법령정보 공동활용 Open API (법제처, https://open.law.go.kr) - 법령 근거 검색(RAG)의 원자료.
 * OC(신청한 계정 ID)와 호출하는 PC 의 IP 등록이 필요합니다. 법령 이름으로 현행 법령을 찾고, 조문 단위 본문을 받습니다.
 */
@Slf4j
@Component
public class LawApiClient {

	/** 법령 검색 결과 - mst(법령일련번호)로 본문을 조회합니다. */
	public record LawInfo(String lawId, String mst, String name, String effectiveDate) {
	}

	// 기본 Java User-Agent 는 봇으로 보고 거절하는 경우가 있어 브라우저 UA 를 씁니다.
	private static final String USER_AGENT = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36";

	private final String oc;
	private final String baseUrl;
	private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

	public LawApiClient(@Value("${law.oc:}") String oc, @Value("${law.base-url:https://www.law.go.kr/DRF}") String baseUrl) {
		this.oc = oc == null ? "" : oc.strip();
		this.baseUrl = baseUrl;
	}

	public boolean isConfigured() {
		return !oc.isEmpty();
	}

	/** 이름이 정확히 같은 현행 법령 (검색은 "민법"으로 "난민법"도 돌려주므로 이름을 맞춰 고릅니다). */
	public LawInfo findLaw(String name) {
		JsonNode root = get("lawSearch.do?target=law&display=50&query=" + enc(name));
		for (JsonNode n : list(root.path("LawSearch").path("law"))) {
			if (name.equals(n.path("법령명한글").asText())) {
				return new LawInfo(n.path("법령ID").asText(), n.path("법령일련번호").asText(), name, n.path("시행일자").asText());
			}
		}
		throw new IllegalStateException("법령을 찾지 못했습니다: " + name);
	}

	/** 법령 본문의 조문 단위 목록 (장 · 절 제목 같은 "전문" 단위는 빼고 "조문"만) */
	public List<JsonNode> articles(String mst) {
		JsonNode root = get("lawService.do?target=law&MST=" + enc(mst));
		List<JsonNode> result = new ArrayList<>();
		for (JsonNode u : list(root.path("법령").path("조문").path("조문단위"))) {
			if ("조문".equals(u.path("조문여부").asText())) result.add(u);
		}
		return result;
	}

	private JsonNode get(String pathAndQuery) {
		if (!isConfigured()) throw new IllegalStateException("law.oc 가 설정되지 않았습니다.");
		String url = baseUrl + "/" + pathAndQuery + "&type=JSON&OC=" + enc(oc);
		try {
			HttpResponse<String> res = http.send(HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(20))
					.header("User-Agent", USER_AGENT).GET().build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
			if (res.statusCode() != 200 || !res.body().stripLeading().startsWith("{")) {
				// IP 미등록 · OC 오류면 HTML 안내 페이지가 옵니다.
				throw new IllegalStateException("국가법령정보 API 응답 오류 (" + res.statusCode() + ") - OC 와 IP 등록을 확인하세요.");
			}
			return JsonUtil.tree(res.body());
		} catch (InterruptedException e) {
			Thread.currentThread().interrupt();
			throw new IllegalStateException("국가법령정보 API 호출이 중단되었습니다.", e);
		} catch (java.io.IOException e) {
			throw new IllegalStateException("국가법령정보 API 호출 실패: " + e.getMessage(), e);
		}
	}

	/** 결과가 1건이면 배열이 아니라 객체로 오는 경우가 있어 둘 다 목록으로 */
	static List<JsonNode> list(JsonNode node) {
		List<JsonNode> out = new ArrayList<>();
		if (node == null || node.isMissingNode() || node.isNull()) return out;
		if (node.isArray()) node.forEach(out::add);
		else out.add(node);
		return out;
	}

	private static String enc(String s) {
		return URLEncoder.encode(s, StandardCharsets.UTF_8);
	}
}
