package com.ssafy.court.batch.ai;

import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.agent.Prompts;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.domain.LegalDoc;

import lombok.RequiredArgsConstructor;

/**
 * 법령 검색 확장 (RAG 색인 보강) - 조문마다 "이 조문이 문제 되는 일상 상황"을 AI 가 일상어로 적습니다.
 *
 * 법령은 "사용대차 · 공작물 · 사무관리" 같은 말로 쓰여 있어, 사용자가 "빌려준 우산", "윗집 발망치" 로 물으면
 * 키워드도 임베딩도 해당 조문에 닿지 못합니다 (평가: 일상 질의 17개 중 hit@3 6개). 조문 쪽 글을 일상어로 넓혀
 * 두 표현 사이를 잇습니다 (document expansion). 이 글은 검색에만 쓰고, 근거로 보여 주는 것은 언제나 법령 본문입니다.
 */
@Component
@RequiredArgsConstructor
public class LawGlossWriter {

	static final int MAX_GLOSS = 300;

	private final AiGateway ai;
	private final Prompts prompts;

	public boolean isAiAvailable() {
		return ai.isAvailable();
	}

	/** 조문 여러 개를 한 번에 → docId 별 상황 설명. 응답에 빠진 조문은 결과에 없습니다 (다음 실행 때 다시 시도). */
	public Map<Long, String> describe(List<LegalDoc> docs) {
		List<Map<String, Object>> input = docs.stream().map(d -> {
			Map<String, Object> m = new LinkedHashMap<>();
			m.put("id", d.getDocId());
			m.put("ref", d.getRef());
			m.put("title", d.getTitle() == null ? "" : d.getTitle());
			m.put("content", d.getContent());
			return m;
		}).toList();
		String answer = ai.call("LEGAL_GLOSS", null, client -> client.prompt().system(prompts.get("legal-gloss"))
				.user(JsonUtil.write(Map.of("articles", input)))
				.options(AiGateway.options(0.3, 3000)).call().content());
		return parse(answer, docs);
	}

	static Map<Long, String> parse(String answer, List<LegalDoc> docs) {
		JsonNode n;
		try {
			n = JsonUtil.tree(answer);
		} catch (IllegalArgumentException e) {
			throw new AiException("AI 응답이 JSON 이 아닙니다.", e);
		}
		Map<Long, String> out = new HashMap<>();
		List<Long> ids = docs.stream().map(LegalDoc::getDocId).toList();
		for (JsonNode item : n.path("items")) {
			long id = item.path("id").asLong(-1);
			String gloss = item.path("gloss").asText("").replaceAll("\\s+", " ").strip();
			if (!ids.contains(id) || gloss.isBlank()) continue;
			out.put(id, gloss.length() <= MAX_GLOSS ? gloss : gloss.substring(0, MAX_GLOSS));
		}
		return out;
	}
}
