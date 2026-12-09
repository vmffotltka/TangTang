package com.ssafy.enjoytrip.auth;

import org.springframework.test.web.servlet.request.RequestPostProcessor;

import com.ssafy.enjoytrip.model.dto.MemberDto;

/** 컨트롤러 테스트용 로그인 - JwtAuthInterceptor 가 토큰을 확인한 뒤와 같은 상태(요청 속성에 로그인 회원)를 만듦 */
public final class TestLogin {

	public static RequestPostProcessor loginAs(String id, String role) {
		MemberDto user = MemberDto.builder().memberId(id).memberName(id).role(role).build();
		return request -> {
			request.setAttribute(AuthConst.LOGIN_USER, user);
			return request;
		};
	}

	private TestLogin() {
	}
}
