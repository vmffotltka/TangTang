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
				return new ClassPathResource("prompts/" + n + ".txt").getContentAsString(StandardCharsets.UTF_8);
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
