package com.ssafy.court.legal;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.agent.Prompts;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.common.JsonUtil;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** 판사·상담의 법령 후보를 사건에 맞는 순서로 재선별합니다. 후보 밖의 조문은 반환하지 않습니다. */
@Slf4j
@Component
@RequiredArgsConstructor
public class LegalReranker {

	public record Result(List<Map<String, Object>> laws, String status) {}

	private final AiGateway ai;
	private final Prompts prompts;

	@Value("${legal.rerank.enabled:true}")
	private boolean enabled = true;
	@Value("${legal.rerank.model:${court.ai.lawyer-model:}}")
	private String model = "";
	@Value("${legal.rerank.candidates:20}")
	private int candidates = 20;

	public int candidateCount() {
		return Math.max(5, Math.min(candidates, 30));
	}

	public Result rerank(Long caseId, String context, List<Map<String, Object>> input, int limit) {
		if (input.isEmpty() || limit <= 0) return new Result(List.of(), "EMPTY");
		Map<String, Map<String, Object>> unique = new LinkedHashMap<>();
		for (Map<String, Object> law : input)
			unique.putIfAbsent(LegalCitations.keyOfRef(String.valueOf(law.get("ref"))), law);
		List<Map<String, Object>> pool = unique.values().stream().limit(candidateCount()).toList();
		if (!enabled) return new Result(pool.stream().limit(limit).toList(), "DISABLED");
		if (!ai.isAvailable()) return new Result(List.of(), "UNAVAILABLE");
		List<Map<String, Object>> numbered = new ArrayList<>();
		for (int i = 0; i < pool.size(); i++) {
			Map<String, Object> law = new LinkedHashMap<>();
			law.put("id", i + 1);
			for (String key : List.of("ref", "title", "chapter", "content"))
				if (pool.get(i).get(key) != null) law.put(key, pool.get(i).get(key));
			numbered.add(law);
		}
		try {
			String user = JsonUtil.write(Map.of("context", context == null ? "" : context, "candidates", numbered, "limit", limit));
			String answer = ai.call("LEGAL_RERANK", caseId, client -> client.prompt()
					.system(prompts.get("legal-rerank")).user(user)
					.options(AiGateway.options(model, 0.0, 200)).call().content());
			List<Map<String, Object>> selected = select(JsonUtil.tree(answer), pool, limit);
			return new Result(selected, "RERANKED");
		} catch (RuntimeException e) {
			// 장애 때 검증되지 않은 상위 결과를 그대로 인용하지 않습니다. 상담·판결 자체는 계속합니다.
			log.warn("[법령 재선별] 사건 {} 재선별 실패 - 근거 없이 계속합니다: {}", caseId, e.getClass().getSimpleName());
			return new Result(List.of(), "FAILED");
		}
	}

	static List<Map<String, Object>> select(JsonNode response, List<Map<String, Object>> pool, int limit) {
		JsonNode ids = response.path("ids");
		if (!ids.isArray()) throw new IllegalArgumentException("재선별 ids 배열이 없습니다.");
		Map<String, Map<String, Object>> selected = new LinkedHashMap<>();
		for (JsonNode id : ids) {
			if (!id.isIntegralNumber() || !id.canConvertToInt()) continue;
			int index = id.intValue() - 1;
			if (index < 0 || index >= pool.size()) continue;
			Map<String, Object> law = pool.get(index);
			selected.putIfAbsent(LegalCitations.keyOfRef(String.valueOf(law.get("ref"))), law);
			if (selected.size() >= limit) break;
		}
		return List.copyOf(selected.values());
	}
}
