package com.ssafy.enjoytrip.controller;

import java.util.Map;

import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseCookie;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.MemberService;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;

/** 로그인 관리 API (F108) - 로그인 · 비밀번호 찾기 모달(auth.js)에서 호출. 로그아웃은 화면 이동이라 MemberController */
@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthRestController {

	public static final String SAVE_ID_COOKIE = "enjoytrip_saveid";
	private static final int SAVE_ID_DAYS = 30;

	private final MemberService memberService;

	/** 로그인 → { id, name } (세션에 회원 저장) / 실패 → 401 */
	@PostMapping("/login")
	public Map<String, String> login(@RequestParam(defaultValue = "") String id,
			@RequestParam(defaultValue = "") String password, @RequestParam(required = false) String saveId,
			HttpServletRequest request, HttpServletResponse response) {
		id = id.trim();
		if (id.isEmpty() || password.isEmpty()) throw ServiceException.badRequest("아이디와 비밀번호를 입력하세요.");

		MemberDto user = memberService.login(id, password);
		if (user == null) throw new ServiceException(401, "아이디 또는 비밀번호가 올바르지 않습니다.");

		// 세션 고정 공격 방지: 로그인하면 세션 ID 를 새로 발급
		HttpSession old = request.getSession(false);
		if (old != null) old.invalidate();
		request.getSession(true).setAttribute(SessionConst.LOGIN_USER, user);

		// 아이디 저장 (체크 해제면 쿠키 삭제)
		// ResponseEntity 의 Set-Cookie 헤더는 Tomcat 이 넣은 세션 쿠키(JSESSIONID)를 덮어쓰므로 response 에 추가
		ResponseCookie cookie = ResponseCookie.from(SAVE_ID_COOKIE, saveId != null ? id : "")
				.path(cookiePath(request))
				.httpOnly(true)
				.maxAge(saveId != null ? SAVE_ID_DAYS * 24 * 60 * 60 : 0)
				.build();
		response.addHeader(HttpHeaders.SET_COOKIE, cookie.toString());
		return Map.of("id", user.getMemberId(), "name", user.getMemberName());
	}

	/** 비밀번호 찾기 - 아이디 + 이메일이 맞으면 임시 비밀번호 발급 → { tempPassword } */
	@PostMapping("/password-reset")
	public Map<String, String> resetPassword(@RequestParam(defaultValue = "") String id,
			@RequestParam(defaultValue = "") String email) {
		if (id.isBlank() || email.isBlank()) throw ServiceException.badRequest("아이디와 이메일을 입력하세요.");
		String tempPassword = memberService.resetPassword(id.trim(), email.trim());
		if (tempPassword == null) throw ServiceException.notFound("일치하는 회원 정보가 없습니다.");
		return Map.of("tempPassword", tempPassword);
	}

	static String cookiePath(HttpServletRequest request) {
		return request.getContextPath().isEmpty() ? "/" : request.getContextPath();
	}
}
