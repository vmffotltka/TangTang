package com.ssafy.enjoytrip.controller;

import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 화면(Vue)에 필요한 공개 설정
 *   GET /api/config → { kakaoJsKey }
 * 카카오맵 JavaScript 키는 브라우저에서 쓰도록 만든 공개 키라 내려보내도 됩니다. (사용 도메인은 Kakao Developers 에서 제한)
 * 공공데이터 인증키 · DB 비밀번호 · AI 키는 서버에만 둡니다.
 */
@RestController
@RequestMapping("/api/config")
public class ConfigRestController {

	private final String kakaoJsKey;

	public ConfigRestController(@Value("${kakao.js-key:}") String kakaoJsKey) {
		this.kakaoJsKey = kakaoJsKey;
	}

	@GetMapping
	public Map<String, String> config() {
		return Map.of("kakaoJsKey", kakaoJsKey);
	}
}
