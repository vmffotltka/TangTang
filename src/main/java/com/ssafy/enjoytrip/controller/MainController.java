package com.ssafy.enjoytrip.controller;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

import com.ssafy.enjoytrip.model.service.BoardService;

import lombok.RequiredArgsConstructor;

/** 메인 - 서비스 소개, 최근 공지사항·여행정보공유 글 */
@Controller
@RequiredArgsConstructor
public class MainController {

	private final BoardService boardService;

	@GetMapping({ "/", "/index" })
	public String index(Model model) {
		model.addAttribute("latestNotices", boardService.latest("notice", 5));
		model.addAttribute("latestBoards", boardService.latest("board", 5));
		return "index";
	}
}
