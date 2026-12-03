package com.ssafy.enjoytrip.controller;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

/**
 * Vue 화면(frontend/ 빌드 결과, static/index.html) 으로 넘기는 경로.
 * 주소창에 /enjoytrip/board/qna 처럼 직접 들어오거나 새로고침해도 Vue 라우터가 화면을 그리도록 index.html 을 돌려줍니다.
 * 아직 JSP 인 화면(여행계획, 핫플, 충전소, 뉴스, 월드컵, 관광지 등록)은 각 컨트롤러가 그대로 처리합니다.
 */
@Controller
public class SpaController {

	@GetMapping({ "/", "/attraction", "/attraction/regist", "/charger", "/news", "/plan", "/hotplace", "/mypage", "/board/{type:board|notice|qna}", "/board/{type:board|notice|qna}/**" })
	public String index() {
		return "forward:/index.html";
	}
}
