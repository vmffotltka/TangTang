package com.ssafy.enjoytrip.external;

import java.net.URI;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import org.jsoup.parser.Parser;

import com.ssafy.enjoytrip.model.dto.NewsDto;

/**
 * 관광지 뉴스 수집 규칙 (F106) - Web Front PJT 의 scripts/news-lib.mjs 를 옮긴 것
 * 네트워크 없이 검색 결과 → 저장할 뉴스 목록으로 바꾸는 순수 로직만 둡니다. (NewsFilterTest)
 */
public final class NewsFilter {

	/**
	 * 검색어(query)로 조회하고, 제목·요약에 keywords 중 하나가 있는 기사만 그 지역으로 남깁니다.
	 * sidoCode 는 news.sido_code (sido 테이블 FK), name 은 sido.sido_name 과 같습니다.
	 */
	public record Region(String sidoCode, String name, String query, List<String> keywords) {
	}

	/** 검색 결과 한 건 (publishedAt: epoch millis, 모르면 0) */
	public record RawNews(String title, String description, String url, long publishedAt, String source) {
	}

	public record RegionResult(Region region, List<RawNews> items) {
	}

	public static final List<Region> REGIONS = List.of(
			new Region("11", "서울", "서울 여행", List.of("서울")),
			new Region("26", "부산", "부산 여행", List.of("부산")),
			new Region("50", "제주", "제주 여행", List.of("제주")),
			new Region("51", "강원", "강원 여행", List.of("강원", "강릉", "속초", "춘천", "평창")),
			new Region("47", "경북", "경북 여행", List.of("경북", "경상북도", "경주", "안동")),
			new Region("12", "전남광주", "전남 여행", List.of("전남", "전라남도", "광주", "여수", "순천")));

	public static final int PER_REGION = 6;

	/** 관광 소개 페이지에 맞지 않는 사건·사고성 기사 */
	static final List<String> EXCLUDE_KEYWORDS = List.of("사고", "추돌", "참사", "사망", "숨져", "부음", "부고", "화재", "실종", "살해", "구속");

	/** 제목 글자 2-gram 유사도가 이 값 이상이면 같은 사건 기사로 보고 하나만 남깁니다. */
	public static final double DUPLICATE_THRESHOLD = 0.15;

	private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

	private NewsFilter() {
	}

	/** <b> 강조 태그와 HTML 엔티티 제거, 공백 정리 */
	public static String cleanText(String html) {
		if (html == null) return "";
		String noTags = html.replaceAll("<[^>]*>", "");
		return Parser.unescapeEntities(noTags, false).replaceAll("\\s+", " ").trim();
	}

	public static String sourceOf(String url) {
		try {
			String host = URI.create(url).getHost();
			return host == null ? "" : host.replaceFirst("^www\\.", "");
		} catch (IllegalArgumentException e) {
			return "";
		}
	}

	public static LocalDate toKstDate(long epochMillis) {
		return epochMillis <= 0 ? null : Instant.ofEpochMilli(epochMillis).atZone(SEOUL).toLocalDate();
	}

	static Set<String> titleBigrams(String title) {
		String text = title.replaceAll("[^가-힣A-Za-z0-9]", "");
		Set<String> grams = new HashSet<>();
		for (int i = 0; i < text.length() - 1; i++) grams.add(text.substring(i, i + 2));
		return grams;
	}

	static double jaccard(Set<String> a, Set<String> b) {
		long shared = a.stream().filter(b::contains).count();
		long union = a.size() + b.size() - shared;
		return union == 0 ? 0 : (double) shared / union;
	}

	/** 두 제목의 글자 2-gram Jaccard 유사도 (0~1) */
	public static double titleSimilarity(String a, String b) {
		return jaccard(titleBigrams(a), titleBigrams(b));
	}

	/**
	 * 지역별 검색 결과에서 저장할 기사 고르기 (최신순)
	 * existingTitles: 이미 저장된 기사 제목 - 같은 사건을 다룬 기사를 다시 넣지 않도록
	 */
	public static List<NewsDto> select(List<RegionResult> results, List<String> existingTitles) {
		Set<String> seenUrls = new HashSet<>();
		List<Set<String>> pickedGrams = new ArrayList<>();
		existingTitles.forEach(t -> pickedGrams.add(titleBigrams(t)));
		List<NewsDto> picked = new ArrayList<>();

		for (RegionResult result : results) {
			int count = 0;
			for (RawNews raw : result.items()) {
				if (count >= PER_REGION) break;
				String title = cleanText(raw.title());
				String summary = cleanText(raw.description());
				String url = raw.url();
				String text = title + " " + summary;
				if (title.isEmpty() || url == null || url.isBlank() || seenUrls.contains(url)) continue;
				if (result.region().keywords().stream().noneMatch(text::contains)) continue;
				if (EXCLUDE_KEYWORDS.stream().anyMatch(text::contains)) continue;

				Set<String> grams = titleBigrams(title);
				if (pickedGrams.stream().anyMatch(p -> jaccard(p, grams) >= DUPLICATE_THRESHOLD)) continue;

				seenUrls.add(url);
				pickedGrams.add(grams);
				NewsDto news = new NewsDto();
				news.setTitle(title);
				news.setSummary(summary);
				news.setSource(raw.source() == null || raw.source().isBlank() ? sourceOf(url) : raw.source());
				news.setUrl(url);
				news.setRegion(result.region().name());
				news.setSidoCode(result.region().sidoCode());
				news.setPublishDate(toKstDate(raw.publishedAt()));
				news.setPublishedAt(raw.publishedAt());
				picked.add(news);
				count++;
			}
		}
		picked.sort(Comparator.comparingLong(NewsDto::getPublishedAt).reversed());
		return picked;
	}
}
