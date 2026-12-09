package com.ssafy.court.auth;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Date;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

import javax.crypto.SecretKey;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;

/**
 * JWT 발급 · 검증 (F02) - Authorization: Bearer &lt;JWT&gt;
 * 로그아웃한 토큰은 만료 시각까지 블랙리스트(jti)에 두어 다시 쓰지 못하게 합니다.
 */
@Component
public class JwtProvider {

	private final SecretKey key;
	private final Duration validity;
	private final Map<String, Instant> revoked = new ConcurrentHashMap<>();

	public JwtProvider(@Value("${jwt.secret}") String secret, @Value("${jwt.access-token-hours:12}") long hours) {
		this.key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
		this.validity = Duration.ofHours(hours);
	}

	public String issue(long memberId, String nickname, String role) {
		Instant now = Instant.now();
		return Jwts.builder()
				.id(UUID.randomUUID().toString())
				.subject(String.valueOf(memberId))
				.claim("nickname", nickname)
				.claim("role", role)
				.issuedAt(Date.from(now))
				.expiration(Date.from(now.plus(validity)))
				.signWith(key)
				.compact();
	}

	/** 유효하지 않으면 null */
	public AuthMember parse(String token) {
		try {
			Claims claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
			if (revoked.containsKey(claims.getId())) return null;
			return new AuthMember(Long.parseLong(claims.getSubject()), claims.get("nickname", String.class),
					claims.get("role", String.class));
		} catch (JwtException | IllegalArgumentException e) {
			return null;
		}
	}

	public void revoke(String token) {
		try {
			Claims claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
			revoked.put(claims.getId(), claims.getExpiration().toInstant());
			revoked.values().removeIf(exp -> exp.isBefore(Instant.now()));
		} catch (JwtException | IllegalArgumentException ignored) {
			// 이미 만료된 토큰은 그대로 둡니다.
		}
	}
}
