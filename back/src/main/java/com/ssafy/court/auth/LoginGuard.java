package com.ssafy.court.auth;

import java.time.Duration;
import java.time.Instant;
import java.util.Locale;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.stereotype.Component;

import com.ssafy.court.common.ApiException;

/**
 * 이메일 로그인 비밀번호 대입 방지 - 같은 이메일로 5번 틀리면 5분 동안 막습니다 (입장번호 로그인과 같은 기준).
 * 가입하지 않은 이메일도 똑같이 세어 가입 여부가 드러나지 않게 합니다.
 * 기록은 서버 메모리에 있어 다시 시작하면 비워집니다. 서버를 여러 대로 늘리면 JWT 블랙리스트와 함께 Redis 로 옮깁니다.
 */
@Component
public class LoginGuard {

	private static final int MAX_FAILURES = 5;
	private static final Duration LOCK = Duration.ofMinutes(5);
	private static final int MAX_ENTRIES = 10_000;

	private record Failures(int count, Instant until) {
	}

	private final ConcurrentHashMap<String, Failures> failures = new ConcurrentHashMap<>();

	public void requireUnlocked(String email) {
		Failures f = failures.get(key(email));
		if (f != null && f.count() >= MAX_FAILURES && f.until().isAfter(Instant.now())) {
			throw new ApiException(429, "비밀번호 입력 횟수를 초과했습니다. 5분 후 다시 시도하세요.");
		}
	}

	public void failed(String email) {
		Instant now = Instant.now();
		if (failures.size() >= MAX_ENTRIES) failures.values().removeIf(f -> f.until().isBefore(now));
		failures.compute(key(email), (k, f) -> new Failures(f == null || f.until().isBefore(now) ? 1 : f.count() + 1, now.plus(LOCK)));
	}

	public void succeeded(String email) {
		failures.remove(key(email));
	}

	private static String key(String email) {
		return email.strip().toLowerCase(Locale.ROOT);
	}
}
