package com.ssafy.enjoytrip.controller;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestAttribute;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.NewsService;

import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;

/** 관광지 뉴스 (F106) - 크롤링해 DB 에 저장한 기사를 지역별로 조회, 수집은 관리자 (JSP + PRG) */
@Controller
@RequestMapping("/news")
@RequiredArgsConstructor
public class NewsController {

	private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

	private final NewsService newsService;

	@GetMapping({ "", "/list" })
	public String list(@RequestParam(defaultValue = "") String region, Model model) {
		region = region.trim();
		model.addAttribute("navKey", "news");
		model.addAttribute("region", region);
		model.addAttribute("regions", newsService.listRegions());
		model.addAttribute("newsList", newsService.listNews(region));
		LocalDateTime last = newsService.getLastCollectedAt();
		model.addAttribute("lastCollectedAt", last == null ? "" : last.format(DATE_TIME));
		return "news/news";
	}

	@PostMapping("/collect")
	public String collect(@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user, HttpSession session) {
		NewsService.CollectResult result = newsService.collect(user);
		session.setAttribute(SessionConst.FLASH, String.format("%s에서 기사 %d건을 골라 새 기사 %d건을 저장했습니다.",
				result.sourceName(), result.found(), result.inserted()));
		return "redirect:/news";
	}
}
