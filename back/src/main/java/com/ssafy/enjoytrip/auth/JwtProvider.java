package com.ssafy.enjoytrip.auth;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Date;

import javax.crypto.SecretKey;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.MemberDto;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.ExpiredJwtException;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;

/**
 * Access Token (JWT, HS256) 발급 · 검증
 * 토큰에는 아이디(sub) · 이름 · 권한만 담습니다. 비밀번호 · 이메일 같은 개인정보는 넣지 않습니다.
 */
@Component
public class JwtProvider {

	private static final String CLAIM_NAME = "name";
	private static final String CLAIM_ROLE = "role";

	private final SecretKey key;
	private final Duration accessTokenTtl;

	public JwtProvider(@Value("${jwt.secret}") String secret,
			@Value("${jwt.access-token-minutes:30}") long accessTokenMinutes) {
		byte[] bytes = secret.getBytes(StandardCharsets.UTF_8);
		if (bytes.length < 32) throw new IllegalStateException("jwt.secret 은 32바이트 이상이어야 합니다.");
		this.key = Keys.hmacShaKeyFor(bytes);
		this.accessTokenTtl = Duration.ofMinutes(accessTokenMinutes);
	}

	public String createAccessToken(MemberDto member) {
		Instant now = Instant.now();
		return Jwts.builder()
				.subject(member.getMemberId())
				.claim(CLAIM_NAME, member.getMemberName())
				.claim(CLAIM_ROLE, member.getRole())
				.issuedAt(Date.from(now))
				.expiration(Date.from(now.plus(accessTokenTtl)))
				.signWith(key)
				.compact();
	}

	/** 서명 · 만료를 확인하고 토큰의 회원 정보를 돌려줌 - 잘못된 토큰이면 401 */
	public MemberDto parse(String token) {
		try {
			Claims claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
			return MemberDto.builder()
					.memberId(claims.getSubject())
					.memberName(claims.get(CLAIM_NAME, String.class))
					.role(claims.get(CLAIM_ROLE, String.class))
					.build();
		} catch (ExpiredJwtException e) {
			throw new ServiceException(401, "로그인이 만료되었습니다. 다시 로그인하세요.");
		} catch (JwtException | IllegalArgumentException e) {
			throw new ServiceException(401, "로그인 정보가 올바르지 않습니다. 다시 로그인하세요.");
		}
	}

	public long getAccessTokenSeconds() {
		return accessTokenTtl.toSeconds();
	}
}
