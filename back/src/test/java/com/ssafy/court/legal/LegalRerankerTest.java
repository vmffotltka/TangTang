package com.ssafy.court.legal;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import com.ssafy.court.agent.Prompts;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.common.JsonUtil;

class LegalRerankerTest {
	private final AiGateway ai = mock(AiGateway.class);
	private final LegalReranker reranker = new LegalReranker(ai, new Prompts());
	private final List<Map<String, Object>> pool = List.of(
			Map.of("ref", "민법 제750조", "content", "손해배상"),
			Map.of("ref", "주택임대차보호법 제6조의3", "content", "계약갱신"),
			Map.of("ref", "민법 제759조", "content", "동물"));

	@Test void followsModelOrderButRejectsUnknownDuplicateAndNonIntegerIds() {
		var selected = LegalReranker.select(JsonUtil.tree("{\"ids\":[2,2,999,0,-1,1.5,\"3\",1,3]}"), pool, 2);
		assertThat(selected).containsExactly(pool.get(1), pool.get(0));
	}

	@Test void respectsAnEmptySelection() {
		when(ai.isAvailable()).thenReturn(true);
		when(ai.call(eq("LEGAL_RERANK"), eq(42L), any())).thenReturn("{\"ids\":[]}");
		var result = reranker.rerank(42L, "오늘 점심 추천", pool, 3);
		assertThat(result.status()).isEqualTo("RERANKED");
		assertThat(result.laws()).isEmpty();
	}

	@Test void keepsOriginalCandidateMetadata() {
		when(ai.isAvailable()).thenReturn(true);
		when(ai.call(eq("LEGAL_RERANK"), eq(42L), any())).thenReturn("{\"ids\":[2,1]}");
		assertThat(reranker.rerank(42L, "임대차", pool, 1).laws()).containsExactly(pool.get(1));
	}

	@Test void missingArrayIsFailureRatherThanAnUnfilteredFallback() {
		when(ai.isAvailable()).thenReturn(true);
		when(ai.call(anyString(), any(), any())).thenReturn("{\"laws\":[]}");
		var result = reranker.rerank(42L, "임대차", pool, 3);
		assertThat(result.status()).isEqualTo("FAILED");
		assertThat(result.laws()).isEmpty();
	}

	@Test void failureDoesNotReturnUnverifiedLaws() {
		when(ai.isAvailable()).thenReturn(true);
		when(ai.call(anyString(), any(), any())).thenThrow(new AiException("timeout"));
		var result = reranker.rerank(42L, "임대차", pool, 3);
		assertThat(result.status()).isEqualTo("FAILED");
		assertThat(result.laws()).isEmpty();
	}

	@Test void unavailableAiAndEmptyPoolDoNotMakeACall() {
		assertThat(reranker.rerank(42L, "임대차", pool, 3).status()).isEqualTo("UNAVAILABLE");
		assertThat(reranker.rerank(42L, "임대차", List.of(), 3).status()).isEqualTo("EMPTY");
		verify(ai, never()).call(anyString(), any(), any());
	}

	@Test void disabledSwitchSupportsControlledComparisons() {
		ReflectionTestUtils.setField(reranker, "enabled", false);
		var result = reranker.rerank(42L, "임대차", pool, 2);
		assertThat(result.status()).isEqualTo("DISABLED");
		assertThat(result.laws()).containsExactly(pool.get(0), pool.get(1));
		verifyNoInteractions(ai);
	}
}
