package com.ssafy.enjoytrip.model.service;

import java.time.Duration;
import java.time.Instant;
import java.util.Comparator;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.stereotype.Component;

/**
 * 진행 중인 여행지 월드컵 대진 (서버 메모리).
 * JWT 로 바꾸면서 HttpSession 을 쓰지 않으므로, 대진은 추측할 수 없는 UUID(id)로 찾습니다.
 * 브라우저는 id 만 기억하고(localStorage), 순위 · 관광지 내용은 서버의 대진만 믿습니다.
 * 마지막으로 쓴 지 2시간이 지난 대진은 지우고, 너무 많아지면 오래된 것부터 지웁니다.
 */
@Component
public class WorldcupStore {

	static final Duration TTL = Duration.ofHours(2);
	static final int MAX_TOURNAMENTS = 2_000;

	private record Entry(WorldcupTournament tournament, Instant lastUsed) {
	}

	private final Map<String, Entry> tournaments = new ConcurrentHashMap<>();

	public void save(WorldcupTournament tournament) {
		evictExpired();
		if (tournaments.size() >= MAX_TOURNAMENTS) {
			tournaments.entrySet().stream()
					.min(Comparator.comparing((Map.Entry<String, Entry> e) -> e.getValue().lastUsed()))
					.ifPresent(oldest -> tournaments.remove(oldest.getKey()));
		}
		tournaments.put(tournament.id(), new Entry(tournament, Instant.now()));
	}

	/** id 의 대진 (없거나 만료됐으면 null) */
	public WorldcupTournament find(String id) {
		if (id == null || id.isBlank()) return null;
		Entry entry = tournaments.computeIfPresent(id, (key, e) ->
				e.lastUsed().plus(TTL).isBefore(Instant.now()) ? null : new Entry(e.tournament(), Instant.now()));
		return entry == null ? null : entry.tournament();
	}

	private void evictExpired() {
		Instant limit = Instant.now().minus(TTL);
		tournaments.values().removeIf(e -> e.lastUsed().isBefore(limit));
	}
}
