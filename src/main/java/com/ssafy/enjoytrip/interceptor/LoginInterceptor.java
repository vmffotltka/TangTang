package com.ssafy.enjoytrip.interceptor;

import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

import com.ssafy.enjoytrip.controller.SessionConst;
import com.ssafy.enjoytrip.exception.ServiceException;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

/**
 * 로그인이 필요한 요청 확인 (등록 경로는 MvcConfigurer)
 * - API(/api/**) → 401 { message } (MvcExceptionHandler)
 * - 화면 → 알림을 남기고 메인으로 이동
 */
@Component
public class LoginInterceptor implements HandlerInterceptor {

	@Override
	public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) throws Exception {
		HttpSession session = request.getSession(false);
		if (session != null && session.getAttribute(SessionConst.LOGIN_USER) != null) return true;

		if (request.getRequestURI().startsWith(request.getContextPath() + "/api/")) {
			throw ServiceException.unauthorized();
		}
		request.getSession().setAttribute(SessionConst.FLASH, "로그인이 필요합니다.");
		response.sendRedirect(request.getContextPath() + "/");
		return false;
	}
}
