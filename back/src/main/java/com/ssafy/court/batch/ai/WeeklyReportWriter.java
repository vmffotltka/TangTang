package com.ssafy.court.batch.ai;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.agent.Prompts;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.batch.domain.WeeklyCase;
import com.ssafy.court.common.JsonUtil;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 생성형 AI 요약 (F903) - 주간 판례집의 사건별 "판결 요지"와 "이번 주 민심" 총평.
 * AI 가 실패하면 판결문 주문과 배심원 집계로 규칙 기반 요지를 만들어 PDF 생성은 계속됩니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class WeeklyReportWriter {

	public record Result(String overview, boolean aiUsed, String message) {
	}

	private final AiGateway ai;
	private final Prompts prompts;

	public Result write(List<WeeklyCase> cases) {
		if (cases.isEmpty()) return new Result("지난주에는 선고된 사건이 없었습니다. 이번 주에는 더 많은 사소한 분쟁이 접수되기를 기다립니다.", false, "대상 사건 없음");
		try {
			List<Map<String, Object>> input = new ArrayList<>();
			for (WeeklyCase c : cases) {
				Map<String, Object> m = new LinkedHashMap<>();
				m.put("caseId", c.getCaseId());
				m.put("caseNo", c.getCaseNo());
				m.put("title", c.getTitle());
				m.put("category", c.getCategory());
				m.put("summary", c.getSummary());
				m.put("aiRuling", rulingLabel(c.getRuling()));
				m.put("orderText", c.getOrderText());
				m.put("reasons", c.getReason());
				m.put("penalty", c.getPenalty());
				m.put("jury", Map.of("원고 승", c.getJuryP(), "피고 승", c.getJuryD(), "화해 권고", c.getJurySettle()));
				m.put("aiAndJuryMatched", c.getIsMatched());
				input.add(m);
			}
			String answer = ai.call("WEEKLY", null, client -> client.prompt().system(prompts.get("weekly-report"))
					.user(JsonUtil.write(input)).options(AiGateway.options(0.5, 1500)).call().content());
			JsonNode n = JsonUtil.tree(answer);
			Map<Long, String> gists = new HashMap<>();
			n.path("cases").forEach(c -> gists.put(c.path("caseId").asLong(), c.path("gist").asText()));
			for (WeeklyCase c : cases) {
				String gist = gists.get(c.getCaseId());
				c.setGist(gist == null || gist.isBlank() ? fallbackGist(c) : gist);
			}
			String overview = n.path("overview").asText("");
			if (overview.isBlank()) throw new AiException("총평이 비어 있습니다.");
			return new Result(overview, true, "AI 요약 완료");
		} catch (AiException | IllegalArgumentException e) {
			log.warn("[주간 판례집] AI 요약 실패 - 규칙 기반 요약으로 대체: {}", e.getMessage());
			cases.forEach(c -> c.setGist(fallbackGist(c)));
			return new Result(fallbackOverview(cases), false, "AI 실패로 규칙 기반 요약: " + e.getMessage());
		}
	}

	static String fallbackGist(WeeklyCase c) {
		return "재판부는 " + withEuro(rulingLabel(c.getRuling())) + " 판단하여 \"" + c.getOrderText() + "\"고 선고하였다. 배심원 " + total(c) + "명 중 "
				+ c.getJuryP() + "명이 원고, " + c.getJuryD() + "명이 피고, " + c.getJurySettle() + "명이 화해 권고를 택했다.";
	}

	static String fallbackOverview(List<WeeklyCase> cases) {
		long matched = cases.stream().filter(c -> Boolean.TRUE.equals(c.getIsMatched())).count();
		long votes = cases.stream().mapToLong(WeeklyCase::getVoteCount).sum();
		return "지난주 화제 사건 " + cases.size() + "건에 배심원 " + votes + "명이 참여했습니다. AI 판사와 민심은 " + cases.size() + "건 중 "
				+ matched + "건에서 같은 결론을 냈습니다." + (matched < cases.size() ? " 엇갈린 사건은 '민심과 법리가 엇갈린 사건'으로 표시했습니다." : "");
	}

	static int total(WeeklyCase c) {
		return c.getJuryP() + c.getJuryD() + c.getJurySettle();
	}

	/** 받침이 있으면 "으로", 없으면 "로" (원고 승으로 / 화해 권고로) */
	static String withEuro(String word) {
		char last = word.charAt(word.length() - 1);
		boolean batchim = last >= '가' && last <= '힣' && (last - '가') % 28 != 0 && (last - '가') % 28 != 8;
		return word + (batchim ? "으로" : "로");
	}

	public static String rulingLabel(String ruling) {
		if (ruling == null) return "-";
		return switch (ruling) {
		case "P" -> "원고 승";
		case "D" -> "피고 승";
		case "SETTLE" -> "화해 권고";
		default -> ruling;
		};
	}
}
