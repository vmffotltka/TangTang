package com.ssafy.enjoytrip.external;

import java.io.IOException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.jsoup.Jsoup;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.util.JsonUtil;

import lombok.RequiredArgsConstructor;

/**
 * 한국관광공사 TourAPI (국문 관광정보 KorService2, 관광사진 PhotoGalleryService1)
 * KorService2 는 법정동 코드 체계라 areaCode 대신 lDongRegnCd / lDongSignguCd 로 조회합니다.
 * API 호출(request)은 빈의 메서드, 응답 변환(toAttraction 등)은 static 함수입니다.
 */
@Component
@RequiredArgsConstructor
public class TourApiClient {

	public static final String KOR_SERVICE = "https://apis.data.go.kr/B551011/KorService2";
	public static final String PHOTO_SERVICE = "https://apis.data.go.kr/B551011/PhotoGalleryService1";

	private final PublicDataClient publicData;

	/** 조회 결과: items + totalCount */
	public record Result(List<JsonNode> items, int totalCount) {
	}

	public Result request(String operation, Map<String, String> params) {
		return request(KOR_SERVICE, operation, params);
	}

	public Result request(String baseUrl, String operation, Map<String, String> params) {
		Map<String, String> query = new LinkedHashMap<>();
		query.put("MobileOS", "ETC");
		query.put("MobileApp", "EnjoyTrip");
		query.put("_type", "json");
		query.putAll(params);

		String text = publicData.get(baseUrl, operation, query).body();
		JsonNode data;
		try {
			data = JsonUtil.parse(text);
		} catch (IOException e) {
			// 키 오류 등은 _type=json 이어도 XML 로 오는 경우가 있습니다.
			throw new ServiceException(502, "TourAPI 응답 오류: " + abbreviate(text));
		}
		JsonNode header = data.path("response").path("header");
		if (header.isMissingNode()) header = data;
		String resultCode = header.path("resultCode").asText();
		if (!"0000".equals(resultCode)) {
			throw new ServiceException(502, "TourAPI 오류 (" + resultCode + "): " + header.path("resultMsg").asText());
		}

		JsonNode body = data.path("response").path("body");
		JsonNode item = body.path("items").path("item"); // 결과가 없으면 items 가 빈 문자열로 옵니다.
		List<JsonNode> items = new ArrayList<>();
		if (item.isArray()) item.forEach(items::add);
		else if (item.isObject()) items.add(item);
		return new Result(items, body.path("totalCount").asInt(0));
	}

	/** API 응답 → 관광지 (프론트 toAttraction() 과 같은 규칙) */
	public static AttractionDto toAttraction(JsonNode item) {
		AttractionDto a = new AttractionDto();
		a.setContentId(item.path("contentid").asText());
		a.setContentTypeId(item.path("contenttypeid").asText());
		a.setTitle(item.path("title").asText());
		a.setAddr(String.join(" ", nonBlank(item.path("addr1").asText(), item.path("addr2").asText())).trim());
		a.setZipcode(item.path("zipcode").asText(""));
		a.setTel(item.path("tel").asText("").replaceAll("<[^>]*>", " ").trim());
		String image = item.path("firstimage").asText("");
		a.setImage(toHttps(image.isBlank() ? item.path("firstimage2").asText("") : image));
		a.setLat(item.path("mapy").asDouble(0));
		a.setLng(item.path("mapx").asDouble(0));
		if (item.hasNonNull("dist") && !item.path("dist").asText().isBlank()) a.setDist(item.path("dist").asDouble());
		String sido = item.path("lDongRegnCd").asText("");
		String gugun = item.path("lDongSignguCd").asText("");
		if (SEJONG_API_CODE.equals(sido)) {
			// 세종은 시도·구군을 합친 36110 으로 옴 → DB 는 시도 36 + 구군 110
			sido = SEJONG_API_CODE.substring(0, 2);
			gugun = SEJONG_API_CODE.substring(2);
		}
		a.setSidoCode(sido);
		a.setGugunCode(gugun);
		return a;
	}

	/** 세종특별자치시의 TourAPI 지역 코드 (시도 자리에 5자리 코드가 옴) */
	public static final String SEJONG_API_CODE = "36110";

	/** DB 시도 코드 → TourAPI lDongRegnCd (세종 36 → 36110) */
	public static String apiSidoCode(String sidoCode) {
		return SEJONG_API_CODE.startsWith(sidoCode) && sidoCode.length() == 2 ? SEJONG_API_CODE : sidoCode;
	}

	/** 구군까지 지정해 조회할 수 있는 시도인지 (세종은 구군이 하나라 시도 코드만 보냄) */
	public static boolean hasGugunQuery(String sidoCode) {
		return !SEJONG_API_CODE.startsWith(sidoCode);
	}

	/** 개요(overview)에 섞인 <br>, &nbsp; 등을 일반 텍스트로 */
	public static String toPlainText(String html) {
		if (html == null || html.isBlank()) return "";
		String withBreaks = html.replaceAll("(?i)<br\\s*/?>", "\n");
		return Jsoup.parse(withBreaks).wholeText().replace(' ', ' ').trim();
	}

	/** 홈페이지 값은 URL 또는 <a href="..."> 로 옵니다. http(s) 주소만 꺼냅니다. */
	public static String extractUrl(String text) {
		if (text == null) return "";
		java.util.regex.Matcher m = java.util.regex.Pattern.compile("https?://[^\\s\"'<>]+|www\\.[^\\s\"'<>]+").matcher(text);
		if (!m.find()) return "";
		String url = m.group();
		return url.startsWith("www.") ? "http://" + url : url;
	}

	public static String toHttps(String url) {
		return url == null ? "" : url.replaceFirst("^http:", "https:");
	}

	private static List<String> nonBlank(String... values) {
		List<String> list = new ArrayList<>();
		for (String v : values) if (v != null && !v.isBlank()) list.add(v);
		return list;
	}

	private static String abbreviate(String text) {
		return text.length() > 200 ? text.substring(0, 200) : text;
	}
}
