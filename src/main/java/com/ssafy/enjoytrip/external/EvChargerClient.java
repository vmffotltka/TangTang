package com.ssafy.enjoytrip.external;

import java.io.IOException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.util.JsonUtil;

import lombok.RequiredArgsConstructor;

/**
 * 한국환경공단 전기자동차 충전소 정보 (EvCharger/getChargerInfo) - F114
 * 충전기 한 대가 한 건이고, 충전소 정보(statId)가 충전기마다 반복됩니다.
 * zcode: 시도 2자리, zscode: 시군구 5자리 행정구역 코드
 */
@Component
@RequiredArgsConstructor
public class EvChargerClient {

	private static final String BASE_URL = "https://apis.data.go.kr/B552584/EvCharger";
	private static final int PAGE_SIZE = 9999;
	private static final int MAX_PAGES = 3;

	private final PublicDataClient publicData;

	public List<JsonNode> getChargerInfo(String zcode, String zscode) {
		List<JsonNode> all = new ArrayList<>();
		for (int page = 1; page <= MAX_PAGES; page++) {
			Map<String, String> params = new LinkedHashMap<>();
			params.put("pageNo", String.valueOf(page));
			params.put("numOfRows", String.valueOf(PAGE_SIZE));
			params.put("zcode", zcode);
			params.put("zscode", zscode);
			params.put("dataType", "JSON");

			JsonNode data = parse(publicData.get(BASE_URL, "getChargerInfo", params).body());
			// 인증키 오류는 공공데이터포털 공통 형식으로 옴 (예: 활용신청하지 않은 API)
			JsonNode portalError = data.path("OpenAPI_ServiceResponse").path("cmmMsgHeader");
			if (!portalError.isMissingNode()) {
				throw new ServiceException(502, "충전소 API 오류: " + portalError.path("returnAuthMsg").asText(portalError.path("errMsg").asText())
						+ " (공공데이터포털에서 '한국환경공단_전기자동차 충전소 정보' 활용신청을 확인하세요)");
			}
			// 응답이 { resultCode, items } 또는 { response: { header, body } } 두 모양으로 옵니다.
			JsonNode root = data.has("response") ? data.path("response") : data;
			JsonNode header = root.has("header") ? root.path("header") : root;
			JsonNode body = root.has("body") ? root.path("body") : root;
			String resultCode = header.path("resultCode").asText();
			if (!"00".equals(resultCode)) {
				throw new ServiceException(502, "충전소 API 오류 (" + resultCode + "): " + header.path("resultMsg").asText());
			}
			JsonNode item = body.path("items").path("item");
			if (item.isArray()) item.forEach(all::add);
			else if (item.isObject()) all.add(item);

			int totalCount = body.path("totalCount").asInt(0);
			if (all.size() >= totalCount || !item.isArray() || item.size() < PAGE_SIZE) break;
		}
		return all;
	}

	private static JsonNode parse(String text) {
		try {
			return JsonUtil.parse(text);
		} catch (IOException e) {
			throw new ServiceException(502, "충전소 API 응답 오류: " + (text.length() > 200 ? text.substring(0, 200) : text));
		}
	}
}
