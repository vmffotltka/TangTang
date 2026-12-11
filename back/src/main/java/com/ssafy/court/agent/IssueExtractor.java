package com.ssafy.court.agent;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.service.TrialRecordService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** extractIssues Tool 의 실제 동작 - 쟁점 2~3개와 유형(FACT/TASTE/PROMISE) */
@Slf4j
@Component
@RequiredArgsConstructor
public class IssueExtractor {

	/** lawQuery - 법령 검색어 (법률 용어 몇 단어). 쟁점 문장 그대로는 "~여부", "의견 차이" 같은 말이 엉뚱한 조문을 끌어와서 따로 받습니다. */
	public record Issue(String issue, String type, String keyword, String lawQuery) {
	}

	private final AiGateway ai;
	private final Prompts prompts;
	private final TrialRecordService recordService;

	public List<Issue> extract(long caseId, Map<String, List<String>> statements) {
		try {
			String answer = ai.call("JUDGE_ISSUE", caseId, client -> client.prompt()
					.system(prompts.get("issues"))
					.user("사건: " + JsonUtil.write(recordService.caseSummary(caseId)) + "\n진술서: " + JsonUtil.write(statements))
					.options(AiGateway.options(0.1, 500)).call().content());
			List<Issue> issues = new ArrayList<>();
			for (JsonNode n : JsonUtil.tree(answer).path("issues")) {
				String type = n.path("type").asText("FACT").toUpperCase();
				if (!List.of("FACT", "TASTE", "PROMISE").contains(type)) type = "FACT";
				issues.add(new Issue(n.path("issue").asText(), type, n.path("keyword").asText(""), n.path("lawQuery").asText("")));
			}
			if (!issues.isEmpty()) return issues.subList(0, Math.min(3, issues.size()));
		} catch (AiException | IllegalArgumentException e) {
			log.info("[쟁점 추출] 규칙 기반으로 대체: {}", e.getMessage());
		}
		return fallback(caseId);
	}

	/** 규칙 기반: 사건 제목 · 요약의 단어로 유형을 추정 */
	List<Issue> fallback(long caseId) {
		Map<String, Object> summary = recordService.caseSummary(caseId);
		String text = summary.get("title") + " " + summary.get("summary");
		String type = text.matches(".*(맛|취향|부먹|찍먹|좋아|선호|온도|스타일).*") ? "TASTE"
				: text.matches(".*(약속|당번|정했|갚|빌려|합의|순서).*") ? "PROMISE" : "FACT";
		String keyword = type.equals("FACT") ? String.valueOf(summary.get("category")) : "";
		return List.of(new Issue(summary.get("summary") + " - 누구의 책임이 더 큰가", type, keyword, ""));
	}
}
