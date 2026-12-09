package com.ssafy.enjoytrip.util;

import java.time.Duration;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Supplier;

/**
 * 외부 API 응답을 잠깐 보관하는 메모리 캐시 (TourAPI 일일 호출 한도 절약)
 * 실패한 호출은 저장하지 않으므로 다음 요청에서 다시 시도합니다.
 */
public class TtlCache<K, V> {

	private record Entry<V>(V value, long expiresAt) {
	}

	private final Map<K, Entry<V>> store = new ConcurrentHashMap<>();
	private final long ttlMillis;
	private final int maxSize;

	public TtlCache(Duration ttl, int maxSize) {
		this.ttlMillis = ttl.toMillis();
		this.maxSize = maxSize;
	}

	public V get(K key, Supplier<V> loader) {
		long now = System.currentTimeMillis();
		Entry<V> entry = store.get(key);
		if (entry != null && entry.expiresAt() > now) return entry.value();

		V value = loader.get();
		if (store.size() >= maxSize) {
			store.entrySet().removeIf(e -> e.getValue().expiresAt() <= now);
			if (store.size() >= maxSize) store.clear();
		}
		store.put(key, new Entry<>(value, now + ttlMillis));
		return value;
	}
}
