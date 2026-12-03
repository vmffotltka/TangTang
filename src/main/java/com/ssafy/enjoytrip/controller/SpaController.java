package com.ssafy.enjoytrip.controller;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

/**
 * Vue 화면(frontend/ 빌드 결과, static/index.html) 으로 넘기는 경로.
 * 주소창에 /enjoytrip/board/qna 처럼 직접 들어오거나 새로고침해도 Vue 라우터가 화면을 그리도록 index.html 을 돌려줍니다.
 */
@Controller
public class SpaController {

	@GetMapping({ "/", "/attraction", "/attraction/regist", "/charger", "/news", "/plan", "/hotplace", "/worldcup", "/worldcup/report", "/mypage", "/board/{type:board|notice|qna}", "/board/{type:board|notice|qna}/**" })
	public String index() {
		return "forward:/index.html";
	}
}
