package com.ssafy.court.batch.ai;

import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.agent.Prompts;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.batch.domain.IssueCandidate;
import com.ssafy.court.batch.domain.NewsSource;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.service.CaseService;

import lombok.RequiredArgsConstructor;

/**
 * 생성형 AI 요약 · 변환 (F903) - 뉴스 한 건을 "양쪽 입장이 갈리는 생활 논쟁" 후보로 바꿉니다.
 * AiGateway 가 3회까지 재시도하고, 그래도 실패하면 AiException 을 던져 Tasklet 이 해당 기사를 skip 하고 batch_log 에 남깁니다.
 */
@Component
@RequiredArgsConstructor
public class IssueConverter {

	private final AiGateway ai;
	private final Prompts prompts;

	public boolean isAiAvailable() {
		return ai.isAvailable();
	}

	public IssueCandidate convert(NewsSource news) {
		String answer = ai.call("TODAY_CASE", null, client -> client.prompt().system(prompts.get("today-case"))
				.user(JsonUtil.write(Map.of("title", news.getTitle(), "press", String.valueOf(news.getPress()),
						"keyword", news.getKeyword(), "body", news.getSummary() == null ? "" : news.getSummary())))
				.options(AiGateway.options(0.6, 600)).call().content());
		JsonNode n;
		try {
			n = JsonUtil.tree(answer);
		} catch (IllegalArgumentException e) {
			throw new AiException("AI 응답이 JSON 이 아닙니다.", e);
		}
		String category = n.path("category").asText("생활");
		if (!CaseService.CATEGORIES.contains(category)) category = "생활";
		IssueCandidate c = new IssueCandidate(n.path("suitable").asBoolean(false), clean(n.path("title").asText(), 40), category,
				clean(n.path("summary").asText(), 200), clean(n.path("plaintiffClaim").asText(), 400),
				clean(n.path("defendantClaim").asText(), 400), Math.max(0, Math.min(100, n.path("debateScore").asInt(0))), true);
		if (c.suitable() && (c.title().isBlank() || c.plaintiffClaim().isBlank() || c.defendantClaim().isBlank())) {
			throw new AiException("AI 응답에 필요한 항목이 비어 있습니다.");
		}
		if (TextSafety.isToxic(c.summary() + c.plaintiffClaim() + c.defendantClaim())) {
			return new IssueCandidate(false, c.title(), category, c.summary(), "", "", 0, true);
		}
		return c;
	}

	/** AI 를 쓸 수 없는 환경: 기사 제목 · 본문으로 최소한의 후보를 만듭니다 (aiUsed=false). */
	public IssueCandidate fallback(NewsSource news) {
		// 제목의 [말머리] 를 떼고, 말줄임표 · 따옴표 앞의 첫 구절만 씁니다.
		String head = news.getTitle().replaceAll("\\[[^]]*]", "").split("···|…|\\.\\.\\.|[\"“”]")[0].replaceAll("['‘’]", "").strip();
		if (head.length() < 6) head = news.getTitle().replaceAll("[\\[\\]\"'“”‘’…·]", " ").replaceAll("\\s+", " ").strip();
		String title = clean(head, 30) + " 논쟁";
		String body = news.getSummary() == null ? news.getTitle() : news.getSummary();
		String summary = clean(body, 150);
		int score = Math.min(100, 40 + news.getRelevance() * 15);
		return new IssueCandidate(true, title, guessCategory(news.getKeyword()), summary,
				"기사 속 상황에서 불편을 겪은 쪽의 입장입니다. 상대의 행동이 일상의 상식과 배려에 어긋났다고 주장합니다.",
				"상대방의 입장입니다. 그럴 만한 사정이 있었고, 문제를 제기한 쪽의 기준이 지나치다고 주장합니다.", score, false);
	}

	static String guessCategory(String keyword) {
		if (keyword == null) return "생활";
		for (Map.Entry<String, List<String>> e : Map.of(
				"이웃", List.of("층간소음", "주차", "이웃", "아파트", "흡연", "엘리베이터", "반려"),
				"직장", List.of("회식", "직장", "연차", "갑질", "알바", "상사", "퇴근"),
				"돈", List.of("더치페이", "축의금", "팁", "환불", "가격"),
				"연애", List.of("연인", "데이트", "커플", "결혼"),
				"음식", List.of("식당", "카페", "배달", "음식", "카공")).entrySet()) {
			if (e.getValue().stream().anyMatch(keyword::contains)) return e.getKey();
		}
		return "생활";
	}

	private static String clean(String s, int max) {
		String t = TextSafety.mask(s == null ? "" : s.strip());
		return t.length() <= max ? t : t.substring(0, max);
	}
}
