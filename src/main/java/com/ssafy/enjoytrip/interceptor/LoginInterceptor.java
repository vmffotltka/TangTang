package com.ssafy.enjoytrip.interceptor;

import org.springframework.stereotype.Component;
import org.springframework.web.cors.CorsUtils;
import org.springframework.web.servlet.HandlerInterceptor;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.exception.ServiceException;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/** 로그인이 필요한 API 확인 (등록 경로는 MvcConfigurer, JwtAuthInterceptor 다음에 실행) → 비로그인이면 401 */
@Component
public class LoginInterceptor implements HandlerInterceptor {

	@Override
	public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
		if (CorsUtils.isPreFlightRequest(request)) return true; // CORS 사전 요청에는 토큰이 없음
		if (request.getAttribute(AuthConst.LOGIN_USER) == null) throw ServiceException.unauthorized();
		return true;
	}
}
