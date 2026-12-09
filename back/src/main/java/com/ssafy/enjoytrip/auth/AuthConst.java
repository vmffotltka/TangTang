package com.ssafy.enjoytrip.auth;

/** 인증 관련 이름 */
public final class AuthConst {

	/** JwtAuthInterceptor 가 Access Token 을 확인한 뒤 요청 속성에 넣는 로그인 회원 (MemberDto: 아이디 · 이름 · 권한) */
	public static final String LOGIN_USER = "loginUser";

	/** Refresh Token 쿠키 이름 (HttpOnly, /api/auth 경로에만 전송) */
	public static final String REFRESH_COOKIE = "enjoytrip_refresh";

	private AuthConst() {
	}
}
