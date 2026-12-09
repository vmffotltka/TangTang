package com.ssafy.court.planner;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

import org.springframework.ai.chat.model.ToolContext;
import org.springframework.stereotype.Component;

import com.ssafy.court.agent.IssueExtractor.Issue;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.tool.JudgeTools;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 판사 Planner (F13, F1206) - Tool 호출 순서와 생략 여부를 코드로 정하고, LLM 은 그 결과만 근거로 판결문을 씁니다.
 *
 * <pre>
 * 1. getCaseSummary, getStatement, getArguments 로 사건 자료 수집 (A/B 익명화, 순서 무작위 - NF02)
 * 2. extractIssues 로 쟁점과 유형 추출
 * 3. 쟁점마다 searchPrecedents
 * 4. 유형이 FACT 인 쟁점에만 webSearch, getPublicStats - 취향(TASTE) · 약속(PROMISE) 다툼은 건너뜀 (NF09)
 * 5. getCategoryStats 로 과거 민심 참고
 * 6. 1~5 결과만 담아 JudgeAgent 에 넘김
 * </pre>
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class JudgePlanner {

	/** Planner 실행 결과 - toolResults 는 판사 프롬프트에 그대로 들어가는 근거 자료 */
	public record Plan(Map<String, String> aliases, List<Issue> issues, Map<String, Object> toolResults,
			List<Map<String, Object>> precedents, List<Map<String, Object>> publicStats, List<String> trace) {
	}

	private final JudgeTools tools;
	private final Random random = new Random();

	public Plan plan(TrialCase c) {
		Map<String, String> aliases = new HashMap<>();
		boolean plaintiffFirst = random.nextBoolean();
		aliases.put("P", plaintiffFirst ? "A" : "B");
		aliases.put("D", plaintiffFirst ? "B" : "A");
		Map<String, Object> ctxMap = new HashMap<>();
		ctxMap.put("caseId", c.getCaseId());
		ctxMap.put("side", "");
		ctxMap.put("aliases", aliases);
		ctxMap.put("category", c.getCategory());
		ToolContext ctx = new ToolContext(ctxMap);

		List<String> trace = new ArrayList<>();
		Map<String, Object> results = new LinkedHashMap<>();

		// 1. 사건 자료
		results.put("getCaseSummary", tools.getCaseSummary(ctx));
		results.put("getStatement", tools.getStatement(ctx));
		results.put("getArguments", tools.getArguments(ctx));
		trace.add("1. getCaseSummary, getStatement(A/B 익명), getArguments");

		// 2. 쟁점
		List<Issue> issues = tools.extractIssues(ctx);
		results.put("extractIssues", issues);
		trace.add("2. extractIssues → " + issues.size() + "개 " + issues.stream().map(Issue::type).toList());

		// 3. 쟁점별 판례 (중복 제거 후 유사도 상위 3건)
		Map<Object, Map<String, Object>> precedentById = new LinkedHashMap<>();
		for (Issue issue : issues) {
			for (Map<String, Object> p : tools.searchPrecedents(issue.issue(), ctx)) {
				precedentById.merge(p.get("caseId"), p, (a, b) -> ((Double) a.get("similarity")) >= ((Double) b.get("similarity")) ? a : b);
			}
		}
		List<Map<String, Object>> precedents = precedentById.values().stream()
				.sorted(Comparator.comparingDouble((Map<String, Object> p) -> (Double) p.get("similarity")).reversed()).limit(3).toList();
		results.put("searchPrecedents", precedents);
		trace.add("3. searchPrecedents x" + issues.size() + " → 판례 " + precedents.size() + "건");

		// 4. 사실 쟁점만 외부 확인
		List<Map<String, Object>> stats = new ArrayList<>();
		List<Object> searches = new ArrayList<>();
		for (Issue issue : issues) {
			if (!"FACT".equals(issue.type())) {
				trace.add("4. [" + issue.type() + "] \"" + cut(issue.issue(), 30) + "\" - webSearch, getPublicStats 건너뜀");
				continue;
			}
			searches.add(tools.webSearch(issue.issue()));
			Map<String, Object> stat = tools.getPublicStats(issue.keyword() == null || issue.keyword().isBlank() ? issue.issue() : issue.keyword());
			stats.add(stat);
			trace.add("4. [FACT] \"" + cut(issue.issue(), 30) + "\" - webSearch, getPublicStats(" + stat.get("keyword") + ")");
		}
		if (!searches.isEmpty()) results.put("webSearch", searches);
		if (!stats.isEmpty()) results.put("getPublicStats", stats);

		// 5. 과거 민심
		results.put("getCategoryStats", tools.getCategoryStats(ctx));
		trace.add("5. getCategoryStats(" + c.getCategory() + ")");
		log.info("[Planner] 사건 {} - {}", c.getCaseNo(), trace);
		return new Plan(aliases, issues, results, precedents, stats, trace);
	}

	private static String cut(String s, int max) {
		return s == null || s.length() <= max ? s : s.substring(0, max) + "…";
	}
}
