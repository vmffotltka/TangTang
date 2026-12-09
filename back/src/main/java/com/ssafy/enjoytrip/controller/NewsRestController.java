package com.ssafy.enjoytrip.controller;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.NewsDto;
import com.ssafy.enjoytrip.model.service.NewsService;

import lombok.RequiredArgsConstructor;

/** 관광지 뉴스 (F106) - 크롤링해 DB 에 저장한 기사를 지역별로 조회, 수집은 관리자 */
@RestController
@RequestMapping("/api/news")
@RequiredArgsConstructor
public class NewsRestController {

	private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

	private final NewsService newsService;

	public record NewsResponse(List<String> regions, List<NewsDto> news, String lastCollectedAt) {
	}

	public record CollectResponse(String message, int found, int inserted) {
	}

	/** 지역(예: 부산)별 뉴스. 지역이 비어 있으면 전체. 필터 버튼용 지역 목록과 마지막 수집 시각을 함께 */
	@GetMapping
	public NewsResponse list(@RequestParam(defaultValue = "") String region) {
		LocalDateTime last = newsService.getLastCollectedAt();
		return new NewsResponse(newsService.listRegions(), newsService.listNews(region.trim()),
				last == null ? "" : last.format(DATE_TIME));
	}

	/** 뉴스 새로 수집 (관리자) - 크롤링에 몇 초 걸림 */
	@PostMapping("/collect")
	public CollectResponse collect(@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		NewsService.CollectResult result = newsService.collect(user);
		return new CollectResponse(String.format("%s에서 기사 %d건을 골라 새 기사 %d건을 저장했습니다.",
				result.sourceName(), result.found(), result.inserted()), result.found(), result.inserted());
	}
}
