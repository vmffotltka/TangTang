package com.ssafy.enjoytrip.controller;

import java.util.Map;

import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseCookie;
import org.springframework.web.bind.annotation.CookieValue;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.AuthService;
import com.ssafy.enjoytrip.model.service.AuthService.Tokens;
import com.ssafy.enjoytrip.model.service.MemberService;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;

/**
 * 로그인 관리 API (F108) - JWT
 *   POST /api/auth/login           { id, password }  → { accessToken, expiresIn, user } + Refresh Token 쿠키
 *   POST /api/auth/refresh         (쿠키)             → { accessToken, expiresIn, user } + 새 Refresh Token 쿠키
 *   POST /api/auth/logout          (쿠키)             → Refresh Token 폐기
 *   POST /api/auth/password-reset  { id, email }     → { tempPassword }
 */
@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthRestController {

	public record LoginRequest(String id, String password) {
	}

	public record PasswordResetRequest(String id, String email) {
	}

	/** 화면에 필요한 회원 정보만 (아이디 · 이름 · 권한) */
	public record UserInfo(String id, String name, String role) {
		static UserInfo of(MemberDto m) {
			return new UserInfo(m.getMemberId(), m.getMemberName(), m.getRole());
		}
	}

	public record TokenResponse(String accessToken, long expiresIn, UserInfo user) {
	}

	private final AuthService authService;
	private final MemberService memberService;

	@PostMapping("/login")
	public TokenResponse login(@RequestBody LoginRequest body, HttpServletRequest request, HttpServletResponse response) {
		String id = body.id() == null ? "" : body.id().trim();
		String password = body.password() == null ? "" : body.password();
		if (id.isEmpty() || password.isEmpty()) throw ServiceException.badRequest("아이디와 비밀번호를 입력하세요.");
		return respond(authService.login(id, password), request, response);
	}

	@PostMapping("/refresh")
	public TokenResponse refresh(@CookieValue(name = AuthConst.REFRESH_COOKIE, required = false) String refreshToken,
			HttpServletRequest request, HttpServletResponse response) {
		try {
			return respond(authService.refresh(refreshToken), request, response);
		} catch (ServiceException e) {
			clearRefreshCookie(request, response);
			throw e;
		}
	}

	@PostMapping("/logout")
	public Map<String, Boolean> logout(@CookieValue(name = AuthConst.REFRESH_COOKIE, required = false) String refreshToken,
			HttpServletRequest request, HttpServletResponse response) {
		authService.logout(refreshToken);
		clearRefreshCookie(request, response);
		return Map.of("loggedOut", true);
	}

	/** 비밀번호 찾기 - 아이디 + 이메일이 맞으면 임시 비밀번호 발급 */
	@PostMapping("/password-reset")
	public Map<String, String> resetPassword(@RequestBody PasswordResetRequest body) {
		String id = body.id() == null ? "" : body.id().trim();
		String email = body.email() == null ? "" : body.email().trim();
		if (id.isEmpty() || email.isEmpty()) throw ServiceException.badRequest("아이디와 이메일을 입력하세요.");
		String tempPassword = memberService.resetPassword(id, email);
		if (tempPassword == null) throw ServiceException.notFound("일치하는 회원 정보가 없습니다.");
		return Map.of("tempPassword", tempPassword);
	}

	private TokenResponse respond(Tokens tokens, HttpServletRequest request, HttpServletResponse response) {
		response.addHeader(HttpHeaders.SET_COOKIE,
				refreshCookie(request, tokens.refreshToken(), authService.refreshTokenSeconds()).toString());
		return new TokenResponse(tokens.accessToken(), authService.accessTokenSeconds(), UserInfo.of(tokens.user()));
	}

	static void clearRefreshCookie(HttpServletRequest request, HttpServletResponse response) {
		response.addHeader(HttpHeaders.SET_COOKIE, refreshCookie(request, "", 0).toString());
	}

	/** JavaScript 에서 읽을 수 없고(HttpOnly) 인증 API 에만 전송되는 쿠키 */
	private static ResponseCookie refreshCookie(HttpServletRequest request, String value, long maxAgeSeconds) {
		return ResponseCookie.from(AuthConst.REFRESH_COOKIE, value)
				.path(request.getContextPath() + "/api/auth")
				.httpOnly(true)
				.secure(request.isSecure())
				.sameSite("Strict")
				.maxAge(maxAgeSeconds)
				.build();
	}
}
