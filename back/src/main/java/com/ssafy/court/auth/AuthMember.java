package com.ssafy.court.auth;

/** JWT 에서 꺼낸 로그인 회원 */
public record AuthMember(long memberId, String nickname, String role) {

	public boolean isAdmin() {
		return "ADMIN".equals(role);
	}
}
