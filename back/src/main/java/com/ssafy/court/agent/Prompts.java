package com.ssafy.court.agent;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

/** resources/prompts/*.txt 프롬프트 템플릿 - {name} 자리표시자를 값으로 바꿉니다 (JSON 예시의 중괄호는 그대로). */
@Component
public class Prompts {

	private final Map<String, String> cache = new ConcurrentHashMap<>();

	public String render(String name, Map<String, String> values) {
		String text = cache.computeIfAbsent(name, n -> {
			try {
				// 스레드의 클래스로더가 아니라 앱의 것으로 읽습니다 - 공용 스레드 풀(CompletableFuture 기본)에서는 jar 안의 파일을 못 찾습니다.
				return new ClassPathResource("prompts/" + n + ".txt", Prompts.class.getClassLoader()).getContentAsString(StandardCharsets.UTF_8);
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
		});
		for (Map.Entry<String, String> e : values.entrySet()) {
			text = text.replace("{" + e.getKey() + "}", e.getValue() == null ? "" : e.getValue());
		}
		return text;
	}

	public String get(String name) {
		return render(name, Map.of());
	}
}
