package com.ssafy.court.batch.tasklet;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HexFormat;
import java.util.List;

import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import org.jsoup.parser.Parser;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.domain.NewsSource;

import lombok.extern.slf4j.Slf4j;

/**
 * 뉴스 RSS 와 기사 본문 수집 (F901, Jsoup).
 * RSS(XML)는 Jsoup XML 파서로 읽고, 본문은 기사 페이지에서 문단이 가장 많은 영역을 골라 텍스트만 남깁니다.
 */
@Slf4j
@Component
public class NewsCrawler {

	private static final String UA = "Mozilla/5.0 (compatible; SasohanCourtBatch/1.0; +https://lab.ssafy.com)";
	private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

	public record Feed(String press, String url) {
	}

	private final List<Feed> feeds = new ArrayList<>();
	private final int timeoutMs;

	public NewsCrawler(@Value("${batch.today-case.feeds}") String[] feedSpecs, @Value("${batch.today-case.timeout-ms:8000}") int timeoutMs) {
		for (String spec : feedSpecs) {
			int i = spec.indexOf('|');
			if (i > 0) feeds.add(new Feed(spec.substring(0, i).strip(), spec.substring(i + 1).strip()));
		}
		this.timeoutMs = timeoutMs;
	}

	public List<Feed> feeds() {
		return feeds;
	}

	/** RSS 하나를 읽어 기사 목록으로 (본문은 아직 RSS 요약만) */
	public List<NewsSource> readFeed(Feed feed, LocalDate runDate) throws Exception {
		Document doc = Jsoup.connect(feed.url()).userAgent(UA).timeout(timeoutMs).ignoreContentType(true)
				.parser(Parser.xmlParser()).get();
		List<NewsSource> list = new ArrayList<>();
		for (Element item : doc.select("item")) {
			String title = text(item.selectFirst("title"));
			String link = text(item.selectFirst("link"));
			if (title.isBlank() || !link.startsWith("http")) continue;
			NewsSource n = new NewsSource();
			n.setRunDate(runDate);
			n.setKeyword("-");
			n.setTitle(title.length() > 290 ? title.substring(0, 290) : title);
			n.setUrl(link.length() > 690 ? link.substring(0, 690) : link);
			n.setUrlHash(sha256(link));
			n.setPress(feed.press());
			n.setSummary(Jsoup.parse(text(item.selectFirst("description"))).text()); // description 안의 HTML 제거
			n.setPublishedAt(parseDate(text(item.selectFirst("pubDate"))));
			list.add(n);
		}
		return list;
	}

	/** 기사 본문 - 문단(p) 텍스트가 가장 많은 영역, 없으면 og:description */
	public String fetchBody(String url) {
		try {
			Document page = Jsoup.connect(url).userAgent(UA).timeout(timeoutMs).followRedirects(true).get();
			page.select("script, style, iframe, figure, figcaption, aside, nav, header, footer, form, .ad, .ads, .advertisement, .copyright, .reporter, .byline").remove();
			Element best = null;
			int bestLen = 0;
			for (Element el : page.select("article, [itemprop=articleBody], #articleBody, #article_body, .article_body, .article-body, .story-news, .news_view, .article_txt, #textBody, .text_area, main")) {
				int len = el.select("p").text().length();
				if (len == 0) len = el.ownText().length();
				if (len > bestLen) {
					best = el;
					bestLen = len;
				}
			}
			String text = best == null ? "" : (best.select("p").isEmpty() ? best.text() : best.select("p").text());
			if (text.length() < 80) {
				Element og = page.selectFirst("meta[property=og:description]");
				if (og != null && og.attr("content").length() > text.length()) text = og.attr("content");
			}
			return text;
		} catch (Exception e) {
			log.debug("본문 수집 실패 {}: {}", url, e.toString());
			return "";
		}
	}

	private static String text(Element el) {
		return el == null ? "" : el.text().strip();
	}

	static LocalDateTime parseDate(String rfc1123) {
		if (rfc1123 == null || rfc1123.isBlank()) return null;
		try {
			return ZonedDateTime.parse(rfc1123.strip(), DateTimeFormatter.RFC_1123_DATE_TIME).withZoneSameInstant(SEOUL).toLocalDateTime();
		} catch (Exception e) {
			return null;
		}
	}

	static String sha256(String s) {
		try {
			return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(s.getBytes(StandardCharsets.UTF_8)));
		} catch (NoSuchAlgorithmException e) {
			throw new IllegalStateException(e);
		}
	}
}
