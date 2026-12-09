package com.ssafy.enjoytrip.model.service;

import com.ssafy.enjoytrip.model.dto.MemberDto;

/** 로그인 (F108) - Access Token(JWT) + Refresh Token 발급 · 재발급 · 폐기 */
public interface AuthService {

	/** 발급 결과 - refreshToken 은 쿠키로만 내려보냄 */
	record Tokens(String accessToken, String refreshToken, MemberDto user) {
	}

	/** 아이디 · 비밀번호가 맞으면 토큰 발급, 아니면 401 */
	Tokens login(String memberId, String password);

	/** Refresh Token 이 유효하면 새 Access Token + 새 Refresh Token (기존 토큰은 폐기), 아니면 401 */
	Tokens refresh(String refreshToken);

	/** 회원정보가 바뀌었을 때 (이름 등) 새 Access Token */
	String reissueAccessToken(String memberId);

	void logout(String refreshToken);

	/** Access Token 유효 시간(초) - 프론트가 만료 전에 재발급할 때 사용 */
	long accessTokenSeconds();

	/** Refresh Token 쿠키 유효 시간(초) */
	long refreshTokenSeconds();
}
