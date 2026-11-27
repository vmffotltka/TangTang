package com.ssafy.enjoytrip.external;

import java.io.IOException;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.parser.Parser;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.util.JsonUtil;

import lombok.RequiredArgsConstructor;

/**
 * 기상청 단기예보 조회서비스 (F111) · 한국천문연구원 출몰시각 정보 (F113)
 * 예전에는 브라우저가 서버 중계(/api/data/*)로 원본 응답을 받아 계산했지만, 이제 서버가 받아 DB 에 저장합니다.
 */
@Component
@RequiredArgsConstructor
public class WeatherApiClient {

	private static final String KMA_BASE_URL = "https://apis.data.go.kr/1360000/VilageFcstInfoService_2.0";
	private static final String RISE_SET_BASE_URL = "https://apis.data.go.kr/B090041/openapi/service/RiseSetInfoService";
	private static final DateTimeFormatter COMPACT_DATE = DateTimeFormatter.BASIC_ISO_DATE;

	private final PublicDataClient publicData;

	/** 출몰시각 (sunrise, sunset 은 'HHmm' 또는 빈 값) */
	public record RiseSet(String location, String sunrise, String sunset) {
	}

	/** 기상청 API 호출 → item 목록 (자료 없음 03 은 빈 목록) */
	public List<JsonNode> kma(String operation, Map<String, String> params) {
		Map<String, String> query = new LinkedHashMap<>();
		query.put("dataType", "JSON");
		query.put("pageNo", "1");
		query.putAll(params);
		String text = publicData.get(KMA_BASE_URL, operation, query).body();

		JsonNode data;
		try {
			data = JsonUtil.parse(text);
		} catch (IOException e) {
			throw new ServiceException(502, "기상청 응답 오류: " + abbreviate(text));
		}
		JsonNode header = data.path("response").path("header");
		if (header.isMissingNode()) {
			JsonNode portal = data.path("OpenAPI_ServiceResponse").path("cmmMsgHeader");
			throw new ServiceException(502, "기상청 오류: " + portal.path("returnAuthMsg").asText(portal.path("errMsg").asText("알 수 없는 응답")));
		}
		String resultCode = header.path("resultCode").asText();
		if ("03".equals(resultCode)) return List.of(); // NO_DATA (발표 직후 등)
		if (!"00".equals(resultCode)) {
			throw new ServiceException(502, "기상청 오류 (" + resultCode + "): " + header.path("resultMsg").asText());
		}
		JsonNode item = data.path("response").path("body").path("items").path("item");
		List<JsonNode> items = new ArrayList<>();
		if (item.isArray()) item.forEach(items::add);
		else if (item.isObject()) items.add(item);
		return items;
	}

	/** 좌표·날짜의 일출·일몰 (가장 가까운 관측 지점 기준) */
	public RiseSet riseSet(LocalDate date, double lat, double lng) {
		Map<String, String> params = new LinkedHashMap<>();
		params.put("locdate", date.format(COMPACT_DATE));
		params.put("latitude", String.format("%.6f", lat));
		params.put("longitude", String.format("%.6f", lng));
		params.put("dnYn", "Y"); // 좌표를 소수로 보냄 (N 이면 도분 형식)
		String text = publicData.get(RISE_SET_BASE_URL, "getLCRiseSetInfo", params).body();

		Document xml = Jsoup.parse(text, "", Parser.xmlParser());
		String resultCode = xml.select("resultCode").text().trim();
		if (!"00".equals(resultCode)) {
			String message = xml.select("returnAuthMsg, errMsg, resultMsg").text().trim();
			throw new ServiceException(502, "출몰시각 오류: " + (message.isEmpty() ? abbreviate(text) : message));
		}
		return new RiseSet(xml.select("item > location").text().trim(),
				xml.select("item > sunrise").text().trim(), xml.select("item > sunset").text().trim());
	}

	private static String abbreviate(String text) {
		return text.length() > 200 ? text.substring(0, 200) : text;
	}
}
