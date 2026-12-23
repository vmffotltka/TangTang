package com.ssafy.court.tool;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.ai.chat.model.ToolContext;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.stereotype.Component;

import com.ssafy.court.agent.IssueExtractor;
import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.service.FactCheckService;
import com.ssafy.court.service.PrecedentService;
import com.ssafy.court.service.TrialRecordService;

import lombok.RequiredArgsConstructor;

/**
 * AI 판사가 쓰는 Tool - Planner(JudgePlanner)가 순서와 생략 여부를 정해 호출합니다.
 * getCaseSummary, getStatement(A/B 익명), getArguments(A/B 익명), extractIssues, searchPrecedents,
 * searchLaws, webSearch, getCategoryStats, getPublicStats
 */
@Component
@RequiredArgsConstructor
public class JudgeTools {

	private final TrialRecordService recordService;
	private final PrecedentService precedentService;
	private final FactCheckService factCheckService;
	private final IssueExtractor issueExtractor;
	private final LegalSearchService legalSearch;

	@Tool(description = "사건번호, 제목, 카테고리, 한 줄 요약을 조회합니다.")
	public Map<String, Object> getCaseSummary(ToolContext ctx) {
		Map<String, Object> m = new LinkedHashMap<>(recordService.caseSummary(ToolContexts.caseId(ctx)));
		Map<String, String> aliases = ToolContexts.aliases(ctx);
		// 한 줄 요약은 사건을 접수한 쪽의 시점입니다 ("룸메이트가 ~" = 접수한 쪽의 상대).
		if (aliases != null) m.put("summaryWrittenBy", "당사자 " + aliases.get("P") + " (사건을 접수한 쪽)");
		return m;
	}

	@Tool(description = "양측의 확정된 진술서를 당사자 A, 당사자 B 로 익명화해 조회합니다. 제시 순서는 무작위입니다.")
	public Map<String, List<String>> getStatement(ToolContext ctx) {
		long caseId = ToolContexts.caseId(ctx);
		Map<String, String> aliases = ToolContexts.aliases(ctx);
		Map<String, List<String>> result = new LinkedHashMap<>();
		for (String side : orderedSides(aliases)) {
			result.put("당사자 " + aliases.get(side), recordService.statementLinesFor(caseId, side, aliases));
		}
		return result;
	}

	@Tool(description = "라운드별 변론 기록을 당사자 A, 당사자 B 로 익명화해 조회합니다.")
	public List<Map<String, Object>> getArguments(ToolContext ctx) {
		return recordService.argumentView(ToolContexts.caseId(ctx), ToolContexts.aliases(ctx));
	}

	@Tool(description = "양측 진술에서 쟁점 2~3개와 각 쟁점의 유형(FACT 사실 / TASTE 취향 / PROMISE 약속)을 추출합니다.")
	public List<IssueExtractor.Issue> extractIssues(ToolContext ctx) {
		return issueExtractor.extract(ToolContexts.caseId(ctx), getStatement(ctx));
	}

	@Tool(description = "쟁점과 비슷한 과거 판례 상위 3건을 찾습니다. 인용할 때는 사건번호를 표기하세요.")
	public List<Map<String, Object>> searchPrecedents(@ToolParam(description = "쟁점 문장") String issue, ToolContext ctx) {
		return precedentService.search(issue, ToolContexts.category(ctx), 3, ToolContexts.caseId(ctx));
	}

	@Tool(description = "쟁점과 관련된 현행 법령 조문을 국가법령정보센터 자료에서 찾습니다 (키워드 + 의미 하이브리드 검색). laws 가 비면 직접 적용되는 법령이 없다는 뜻입니다.")
	public Map<String, Object> searchLaws(@ToolParam(description = "쟁점 문장이나 상황") String query) {
		return legalSearch.toolResult(query, 3);
	}

	/** Planner 용 - 여러 질의 결과를 순위로 합치려면 질의마다 후보를 넉넉히 받아야 합니다 (Tool 로 노출하지 않음). */
	public Map<String, Object> searchLaws(String query, int k) {
		return legalSearch.toolResult(query, k);
	}

	/** 재선별에 쓸 본문과 넓은 후보 목록 (LLM Tool로 노출하지 않음). */
	public List<Map<String, Object>> lawCandidates(String query, int k) {
		return legalSearch.candidates(query, k);
	}

	@Tool(description = "사실관계 확인이 필요한 쟁점을 외부 웹 검색으로 확인합니다. 유형이 FACT 인 쟁점에만 사용합니다.")
	public Map<String, Object> webSearch(@ToolParam(description = "확인할 사실") String query) {
		return factCheckService.webSearch(query);
	}

	@Tool(description = "같은 카테고리 과거 사건의 AI 판결과 배심원 다수결 분포를 조회합니다. 이번 사건 투표는 포함하지 않습니다.")
	public Map<String, Object> getCategoryStats(ToolContext ctx) {
		return factCheckService.categoryStats(ToolContexts.category(ctx), ToolContexts.caseId(ctx));
	}

	@Tool(description = "쟁점과 관련된 공공 통계(통계청 KOSIS)를 조회합니다. 판결문에 출처와 기준 시점을 함께 인용합니다. 유형이 FACT 인 쟁점에만 사용합니다.")
	public Map<String, Object> getPublicStats(@ToolParam(description = "통계 검색 키워드 (예: 가사노동시간, 1인 가구)") String keyword) {
		return factCheckService.publicStats(keyword);
	}

	/** A 가 먼저 오도록 - 별칭 자체를 무작위로 정했으므로 제시 순서도 무작위가 됩니다. */
	private static List<String> orderedSides(Map<String, String> aliases) {
		List<String> sides = new ArrayList<>(aliases.keySet());
		sides.sort((a, b) -> aliases.get(a).compareTo(aliases.get(b)));
		return sides;
	}
}
