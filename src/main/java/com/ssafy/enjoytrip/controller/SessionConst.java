package com.ssafy.enjoytrip.controller;

/** 세션 속성 이름 (JSP 의 sessionScope.userinfo / sessionScope.flash 와 같아야 함) */
public final class SessionConst {

	/** 로그인한 회원 (MemberDto, 비밀번호 제외) */
	public static final String LOGIN_USER = "userinfo";

	/** 다음 화면에서 한 번만 보여줄 알림 (header.jspf 가 alert 로 보여주고 지움) */
	public static final String FLASH = "flash";

	private SessionConst() {
	}
}
