package com.ssafy.court.planner;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.Map;
import java.util.stream.IntStream;

import org.junit.jupiter.api.Test;

import com.ssafy.court.agent.IssueExtractor.Issue;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.legal.LegalReranker;
import com.ssafy.court.tool.JudgeTools;

class JudgePlannerRerankingTest {
	@Test void sendsWideCandidatesAndAnonymousFactsToReranker() {
		JudgeTools tools = mock(JudgeTools.class);
		LegalReranker reranker = mock(LegalReranker.class);
		when(reranker.candidateCount()).thenReturn(20);
		TrialCase c = new TrialCase(); c.setCaseId(42L); c.setTitle("임대차 분쟁"); c.setSummary("갱신 거절");
		when(tools.getCaseSummary(any())).thenReturn(Map.of("title", c.getTitle()));
		when(tools.getStatement(any())).thenReturn(Map.of("당사자 A", List.of("[진술] 갱신 요청"), "당사자 B", List.of("[진술] 갱신 거절")));
		when(tools.extractIssues(any())).thenReturn(List.of(new Issue("갱신 약속", "PROMISE", "", "임대차 갱신")));
		List<Map<String, Object>> pool = IntStream.range(1, 21)
				.mapToObj(i -> Map.<String, Object>of("ref", "민법 제" + i + "조", "content", "본문")).toList();
		when(tools.lawCandidates(anyString(), eq(20))).thenReturn(pool);
		when(reranker.rerank(eq(42L), contains("당사자 A"), anyList(), eq(5)))
				.thenReturn(new LegalReranker.Result(List.of(pool.get(19)), "RERANKED"));
		var plan = new JudgePlanner(tools, reranker).plan(c);
		assertThat(plan.laws()).containsExactly(pool.get(19));
		assertThat(plan.toolResults().get("searchLaws")).isEqualTo(plan.laws());
		verify(reranker).rerank(eq(42L), contains("당사자 B"), argThat(laws -> laws.size() == 20), eq(5));
		verify(tools, never()).searchLaws(anyString(), anyInt());
		verify(tools, never()).webSearch(anyString());
	}
}
