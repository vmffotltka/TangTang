package com.ssafy.court.service;

import java.io.IOException;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicLong;
import java.util.function.Function;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.JsonUtil;

import jakarta.annotation.PreDestroy;
import lombok.extern.slf4j.Slf4j;

/**
 * 라이브 배심 실시간 전송 (SSE).
 * 표가 들어올 때마다 보내지 않고 세션을 "바뀜"으로 표시해 두었다가, tick(기본 300ms)마다 바뀐 세션의 상태를
 * 한 번만 만들어 연결된 모든 화면에 보냅니다. 표가 몰려도 DB 집계는 세션당 tick 한 번 - O(세션 수), 전송은 O(연결 수).
 */
@Slf4j
@Component
public class LiveHub {

	/** 다른 사건 표가 들어왔을 때 어느 세션을 갱신할지 - 세션 코드 → 띄운 사건 */
	private final Map<String, Long> caseOf = new ConcurrentHashMap<>();
	private final Map<String, Set<SseEmitter>> listeners = new ConcurrentHashMap<>();
	private final Set<String> dirty = ConcurrentHashMap.newKeySet();
	private final ScheduledExecutorService ticker = Executors.newSingleThreadScheduledExecutor(r -> {
		Thread t = new Thread(r, "live-hub");
		t.setDaemon(true);
		return t;
	});
	private final int maxListeners;
	private final AtomicLong broadcasts = new AtomicLong();
	private volatile Function<String, Map<String, Object>> source = code -> Map.of();

	public LiveHub(@Value("${court.live.tick-ms:300}") long tickMs, @Value("${court.live.max-listeners:2000}") int maxListeners) {
		this.maxListeners = maxListeners;
		ticker.scheduleWithFixedDelay(this::flush, tickMs, tickMs, TimeUnit.MILLISECONDS);
	}

	/** 상태 만드는 쪽 (LiveJuryService) - 서로를 생성자로 받으면 순환이라 등록으로 받습니다. */
	void source(Function<String, Map<String, Object>> source) {
		this.source = source;
	}

	public SseEmitter subscribe(String code, Long caseId) {
		watch(code, caseId);
		return register(code, JsonUtil.write(source.apply(code)));
	}

	/** 같은 시각에 들어온 방청객은 다음 tick에서 한 번에 첫 목록을 받습니다. */
	SseEmitter subscribeShared(String code) {
		return register(code, null);
	}

	private SseEmitter register(String code, String initial) {
		SseEmitter emitter = new SseEmitter(TimeUnit.HOURS.toMillis(2));
		Runnable remove = () -> listeners.computeIfPresent(code, (k, set) -> {
			set.remove(emitter);
			return set.isEmpty() ? null : set;
		});
		emitter.onCompletion(remove);
		emitter.onTimeout(remove);
		emitter.onError(e -> remove.run());
		Set<SseEmitter> set = listeners.compute(code, (k, current) -> {
			if (current == null) current = ConcurrentHashMap.newKeySet();
			if (current.size() >= maxListeners) throw ApiException.conflict("접속자가 너무 많습니다. 잠시 뒤 다시 시도하세요.");
			current.add(emitter);
			return current;
		});
		if (initial != null) send(emitter, set, initial);
		touch(code);
		return emitter;
	}

	void keepAlive() {
		ticker.scheduleWithFixedDelay(() -> listeners.forEach((code, set) -> {
			for (SseEmitter emitter : set) {
				try {
					emitter.send(SseEmitter.event().comment("keep-alive"));
				} catch (IOException | IllegalStateException e) {
					set.remove(emitter);
				}
			}
			listeners.computeIfPresent(code, (key, current) -> current.isEmpty() ? null : current);
		}), 15, 15, TimeUnit.SECONDS);
	}

	public void watch(String code, Long caseId) {
		if (caseId == null) caseOf.remove(code);
		else caseOf.put(code, caseId);
	}

	public void touch(String code) {
		dirty.add(code);
	}

	public int listenerCount(String code) {
		Set<SseEmitter> set = listeners.get(code);
		return set == null ? 0 : set.size();
	}

	public long broadcasts() {
		return broadcasts.get();
	}

	/** 표가 저장(커밋)된 뒤 - 그 사건을 띄운 세션만 표시 */
	@TransactionalEventListener(fallbackExecution = true)
	public void onVote(VoteService.VoteCast event) {
		touchCase(event.caseId());
	}

	@TransactionalEventListener
	public void onDeadline(JuryConsentService.VoteClosing event) {
		touchCase(event.caseId());
	}

	private void touchCase(long id) {
		caseOf.forEach((code, caseId) -> {
			if (caseId == id) dirty.add(code);
		});
	}

	void flush() {
		for (String code : dirty.toArray(String[]::new)) {
			dirty.remove(code);
			Set<SseEmitter> set = listeners.get(code);
			if (set == null || set.isEmpty()) continue;
			try {
				String json = JsonUtil.write(source.apply(code));
				for (SseEmitter emitter : set.toArray(SseEmitter[]::new)) send(emitter, set, json);
				broadcasts.incrementAndGet();
			} catch (RuntimeException e) {
				if (listeners.remove(code, set)) set.forEach(SseEmitter::complete);
				log.warn("[라이브] {} 상태 전송 실패: {}", code, e.getMessage());
			}
		}
	}

	private static void send(SseEmitter emitter, Set<SseEmitter> set, String json) {
		try {
			emitter.send(SseEmitter.event().name("state").data(json, MediaType.APPLICATION_JSON));
		} catch (IOException | IllegalStateException e) {
			set.remove(emitter);
		}
	}

	@PreDestroy
	void stop() {
		ticker.shutdownNow();
		listeners.values().forEach(set -> set.forEach(SseEmitter::complete));
	}
}
