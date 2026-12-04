package com.ssafy.enjoytrip.external;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.jsoup.Jsoup;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.util.JsonUtil;

/**
 * 카카오 공식 REST API (dapi.kakao.com) - 관광지 후기(F119)에 씀
 * - 다음 블로그 검색: "관광지 이름 후기" 로 블로그 글 제목 · 요약 · 썸네일 · 원문 링크
 * - 카카오 로컬 키워드 검색: 관광지 좌표 근처에서 이름이 같은 장소의 카카오맵 페이지 주소
 * 카카오맵의 별점 · 리뷰는 공식 API 로 제공되지 않고, 장소 페이지를 긁어 오는 것은 약관상 금지라 링크로만 연결합니다.
 * REST API 키는 서버 설정(kakao.rest-key)에만 두고 브라우저에는 내려보내지 않습니다.
 */
@Component
public class KakaoSearchClient {

	private static final String BLOG_URL = "https://dapi.kakao.com/v2/search/blog";
	private static final String KEYWORD_URL = "https://dapi.kakao.com/v2/local/search/keyword.json";

	private final String restKey;

	public KakaoSearchClient(@Value("${kakao.rest-key:}") String restKey) {
		this.restKey = restKey == null ? "" : restKey.trim();
	}

	public boolean hasKey() {
		return !restKey.isEmpty();
	}

	/** 블로그 글 (HTML 태그 · 엔티티는 빼고 평문으로) */
	public record Blog(String title, String contents, String url, String blogName, String thumbnail, String datetime) {
	}

	/** 카카오맵 장소 */
	public record Place(String id, String name, String category, String url) {
	}

	public List<Blog> searchBlogs(String query, int size) {
		String url = BLOG_URL + "?query=" + PublicDataClient.encode(query) + "&sort=accuracy&size=" + size;
		return parseBlogs(call(url, "다음 블로그 검색"));
	}

	/** 좌표 근처(반경 radius m)에서 이름이 같은 장소. 없으면 null (엉뚱한 장소로 잇지 않도록) */
	public Place findPlace(String name, double lat, double lng, int radius) {
		String url = KEYWORD_URL + "?query=" + PublicDataClient.encode(name) + "&x=" + lng + "&y=" + lat
				+ "&radius=" + radius + "&sort=distance&size=15";
		return pickPlace(name, parsePlaces(call(url, "카카오 장소 검색")));
	}

	private String call(String url, String label) {
		if (!hasKey()) throw new ServiceException(503, "카카오 REST API 키가 설정되지 않았습니다.");
		PublicDataClient.Response res = PublicDataClient.send(url, Map.of("Authorization", "KakaoAK " + restKey));
		if (res.status() != 200) throw new ServiceException(502, label + " 오류 " + res.status());
		return res.body();
	}

	static List<Blog> parseBlogs(String json) {
		List<Blog> list = new ArrayList<>();
		for (JsonNode d : documents(json)) {
			String url = d.path("url").asText("");
			if (!url.startsWith("http")) continue;
			list.add(new Blog(plain(d.path("title").asText("")), plain(d.path("contents").asText("")), url,
					plain(d.path("blogname").asText("")), httpsUrl(d.path("thumbnail").asText("")), d.path("datetime").asText("")));
		}
		return list;
	}

	static List<Place> parsePlaces(String json) {
		List<Place> list = new ArrayList<>();
		for (JsonNode d : documents(json)) {
			list.add(new Place(d.path("id").asText(""), d.path("place_name").asText(""), d.path("category_name").asText(""),
					httpsUrl(d.path("place_url").asText(""))));
		}
		return list;
	}

	/** 가까운 순 목록에서 이름이 같거나(공백 · 괄호 무시) 한쪽이 다른 쪽을 포함하는 첫 장소 */
	static Place pickPlace(String name, List<Place> places) {
		String target = normalize(name);
		if (target.isEmpty()) return null;
		for (Place p : places) {
			if (normalize(p.name()).equals(target)) return p;
		}
		for (Place p : places) {
			String n = normalize(p.name());
			if (!n.isEmpty() && (n.contains(target) || target.contains(n))) return p;
		}
		return null;
	}

	static String normalize(String name) {
		return name == null ? "" : name.replaceAll("\\(.*?\\)|\\[.*?\\]", "").replaceAll("[\\s·.,'\"-]", "").toLowerCase();
	}

	private static Iterable<JsonNode> documents(String json) {
		try {
			return JsonUtil.parse(json).path("documents");
		} catch (IOException e) {
			throw new ServiceException(502, "카카오 API 응답을 읽지 못했습니다.", e);
		}
	}

	/** <b>강조</b> 태그와 &#39; 같은 엔티티를 지운 평문 */
	static String plain(String html) {
		return Jsoup.parse(html).text();
	}

	/** 섞인 콘텐츠 경고가 나지 않도록 썸네일 · 카카오맵 주소의 http 는 https 로 (카카오 주소는 https 를 지원) */
	static String httpsUrl(String url) {
		return url != null && url.startsWith("http://") ? "https://" + url.substring(7) : (url == null ? "" : url);
	}
}
