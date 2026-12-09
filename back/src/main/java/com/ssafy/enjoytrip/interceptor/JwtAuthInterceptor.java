package com.ssafy.enjoytrip.interceptor;

import org.springframework.http.HttpHeaders;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.auth.JwtProvider;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;

/**
 * 모든 API 요청에서 Authorization: Bearer 토큰을 확인해 로그인 회원을 요청 속성(AuthConst.LOGIN_USER)에 넣습니다.
 * - 토큰이 없으면 비로그인으로 통과 (로그인 필수 여부는 LoginInterceptor · 서비스가 판단)
 * - 토큰이 있는데 만료 · 위조면 401 → 프론트가 /api/auth/refresh 로 재발급 후 다시 요청
 */
@Component
@RequiredArgsConstructor
public class JwtAuthInterceptor implements HandlerInterceptor {

	private static final String BEARER = "Bearer ";

	private final JwtProvider jwtProvider;

	@Override
	public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
		String header = request.getHeader(HttpHeaders.AUTHORIZATION);
		if (header != null && header.startsWith(BEARER)) {
			request.setAttribute(AuthConst.LOGIN_USER, jwtProvider.parse(header.substring(BEARER.length()).trim()));
		}
		return true;
	}
}
