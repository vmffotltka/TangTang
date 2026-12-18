package com.ssafy.court.service;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/**
 * 라이브 배심 입장 제한 - IP 마다 최근 1분 동안 입장 수(슬라이딩 윈도).
 * 발표장은 와이파이 하나(NAT)라 청중 전체가 같은 IP 로 보일 수 있어 한도를 넉넉히 둡니다.
 * 표 중복은 DB 의 (사건, 회원) 유일 키가 막고, 이 제한은 손님 계정을 마구 찍어내는 것을 막습니다.
 */
@Component
public class LiveJoinLimiter {

	private static final long WINDOW_MS = 60_000;
	private static final int MAX_KEYS = 10_000;
	private final Map<String, Deque<Long>> hits = new ConcurrentHashMap<>();
	private final int perMinute;

	public LiveJoinLimiter(@Value("${court.live.joins-per-ip-per-minute:120}") int perMinute) {
		this.perMinute = perMinute;
	}

	/** 들어와도 되면 true (기록까지 함) */
	public boolean tryAcquire(String key) {
		return tryAcquire(key, System.currentTimeMillis());
	}

	boolean tryAcquire(String key, long now) {
		if (hits.size() >= MAX_KEYS) hits.entrySet().removeIf(e -> {
			synchronized (e.getValue()) {
				return e.getValue().isEmpty() || e.getValue().peekLast() < now - WINDOW_MS;
			}
		});
		Deque<Long> q = hits.computeIfAbsent(key, k -> new ArrayDeque<>());
		synchronized (q) {
			while (!q.isEmpty() && q.peekFirst() <= now - WINDOW_MS) q.pollFirst();
			if (q.size() >= perMinute) return false;
			q.addLast(now);
			return true;
		}
	}
}
