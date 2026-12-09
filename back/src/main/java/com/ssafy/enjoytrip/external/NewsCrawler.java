package com.ssafy.enjoytrip.external;

import java.io.IOException;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import org.jsoup.parser.Parser;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.NewsFilter.RawNews;
import com.ssafy.enjoytrip.external.NewsFilter.Region;
import com.ssafy.enjoytrip.external.NewsFilter.RegionResult;
import com.ssafy.enjoytrip.util.JsonUtil;

/**
 * 관광지 뉴스 크롤링 (F106)
 * - 네이버 API 키가 있으면 NAVER API HUB 뉴스 검색 (정확도순 100건)
 * - 없으면 Google 뉴스 RSS 검색 결과를 크롤링
 * 키는 config.properties 의 naver.client-id / naver.client-secret
 */
@Component
public class NewsCrawler {

	// 검색 API 는 2026-07-31 부로 NAVER API HUB(네이버 클라우드 플랫폼)로 이관되었습니다.
	private static final String NAVER_URL = "https://naverapihub.apigw.ntruss.com/search/v1/news";
	private static final String GOOGLE_RSS_URL = "https://news.google.com/rss/search";

	private final String naverClientId;
	private final String naverClientSecret;

	public NewsCrawler(@Value("${naver.client-id:}") String naverClientId,
			@Value("${naver.client-secret:}") String naverClientSecret) {
		this.naverClientId = naverClientId == null ? "" : naverClientId.trim();
		this.naverClientSecret = naverClientSecret == null ? "" : naverClientSecret.trim();
	}

	public record CrawlResult(String sourceName, List<RegionResult> results) {
	}

	public CrawlResult crawl() {
		boolean naver = !naverClientId.isEmpty() && !naverClientSecret.isEmpty();
		List<RegionResult> results = new ArrayList<>();
		for (Region region : NewsFilter.REGIONS) {
			results.add(new RegionResult(region, naver ? searchNaver(region.query()) : searchGoogleRss(region.query())));
		}
		return new CrawlResult(naver ? "네이버 뉴스 검색" : "Google 뉴스 RSS", results);
	}

	List<RawNews> searchNaver(String query) {
		String url = NAVER_URL + "?query=" + PublicDataClient.encode(query) + "&display=100&sort=sim";
		PublicDataClient.Response res = PublicDataClient.send(url, Map.of(
				"X-NCP-APIGW-API-KEY-ID", naverClientId,
				"X-NCP-APIGW-API-KEY", naverClientSecret));
		if (res.status() != 200) {
			throw new ServiceException(502, "네이버 뉴스 API 오류 " + res.status() + " (" + query + ")");
		}
		List<RawNews> list = new ArrayList<>();
		try {
			for (JsonNode item : JsonUtil.parse(res.body()).path("items")) {
				String link = item.path("originallink").asText("");
				if (link.isBlank()) link = item.path("link").asText("");
				list.add(new RawNews(item.path("title").asText(), item.path("description").asText(), link,
						parseRfc1123(item.path("pubDate").asText()), ""));
			}
		} catch (IOException e) {
			throw new ServiceException(502, "네이버 뉴스 API 응답을 읽지 못했습니다.", e);
		}
		return list;
	}

	static List<RawNews> searchGoogleRss(String query) {
		String url = GOOGLE_RSS_URL + "?q=" + PublicDataClient.encode(query) + "&hl=ko&gl=KR&ceid=KR:ko";
		PublicDataClient.Response res = PublicDataClient.send(url, Map.of("User-Agent", "Mozilla/5.0 (EnjoyTrip news crawler)"));
		if (res.status() != 200) {
			throw new ServiceException(502, "Google 뉴스 RSS 오류 " + res.status() + " (" + query + ")");
		}
		return parseGoogleRss(res.body());
	}

	/** Google 뉴스 RSS → 기사 목록 (제목 끝의 " - 언론사" 는 떼고 언론사는 source 로) */
	static List<RawNews> parseGoogleRss(String xml) {
		Document doc = Jsoup.parse(xml, "", Parser.xmlParser());
		List<RawNews> list = new ArrayList<>();
		for (Element item : doc.select("item")) {
			String source = item.select("source").text();
			String title = item.select("title").text();
			if (!source.isBlank() && title.endsWith(" - " + source)) {
				title = title.substring(0, title.length() - source.length() - 3);
			}
			// description 은 기사 링크 HTML 이라 제목과 같으면 요약으로 쓰지 않음
			String description = NewsFilter.cleanText(Parser.unescapeEntities(item.select("description").text(), false));
			if (description.startsWith(title)) description = "";
			list.add(new RawNews(title, description, item.select("link").text(), parseRfc1123(item.select("pubDate").text()), source));
		}
		return list;
	}

	static long parseRfc1123(String value) {
		try {
			return ZonedDateTime.parse(value.trim(), DateTimeFormatter.RFC_1123_DATE_TIME).toInstant().toEpochMilli();
		} catch (DateTimeParseException | NullPointerException e) {
			return 0;
		}
	}
}
