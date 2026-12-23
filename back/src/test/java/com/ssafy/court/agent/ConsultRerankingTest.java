package com.ssafy.court.agent;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.Map;
import java.util.function.Function;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.ai.chat.client.ChatClient;

import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.domain.ConsultMessage;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.legal.LegalReranker;
import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.service.FactSlotService;
import com.ssafy.court.service.TrialRecordService;
import com.ssafy.court.tool.ConsultTools;

import reactor.core.publisher.Flux;

class ConsultRerankingTest {
	@ParameterizedTest @ValueSource(strings = {"TRIAL", "CONSULT"})
	void bothConsultationRoutesUseReselectedLawsAndRecentHistory(String type) {
		AiGateway ai = mock(AiGateway.class);
		ChatClient client = mock(ChatClient.class, RETURNS_DEEP_STUBS);
		when(ai.stream(eq("CONSULT"), eq(42L), any())).thenAnswer(call -> {
			Function<ChatClient, Flux<String>> request = call.getArgument(2);
			request.apply(client);
			return Flux.just("상담 응답");
		});
		FactSlotService facts = mock(FactSlotService.class);
		when(facts.missingSlots(42L, "P")).thenReturn(List.of("WHAT"));
		LegalSearchService search = mock(LegalSearchService.class);
		LegalReranker reranker = mock(LegalReranker.class);
		when(reranker.candidateCount()).thenReturn(20);
		var irrelevant = Map.<String, Object>of("ref", "민법 제9999조", "content", "후보에서 탈락한 본문");
		var relevant = Map.<String, Object>of("ref", "주택임대차보호법 제6조의3", "content", "선택된 본문");
		when(search.candidates(anyString(), eq(20))).thenReturn(List.of(irrelevant, relevant));
		when(reranker.rerank(eq(42L), anyString(), anyList(), eq(3)))
				.thenReturn(new LegalReranker.Result(List.of(relevant), "RERANKED"));
		var agent = new ConsultAgent(ai, new Prompts(), mock(ConsultTools.class), facts,
				mock(TrialRecordService.class), search, reranker);
		TrialCase c = new TrialCase(); c.setCaseId(42L); c.setType(type); c.setTitle("전세"); c.setSummary("갱신 거절");
		ConsultMessage previous = new ConsultMessage(); previous.setRole("USER"); previous.setContent("이전에 갱신을 요청했어요");
		assertThat(agent.stream(c, "P", List.of(previous), "근거가 뭔가요").blockLast()).isEqualTo("상담 응답");
		verify(reranker).rerank(eq(42L), contains("이전에 갱신을 요청했어요"), anyList(), eq(3));
		verify(client.prompt()).system(argThat((String prompt) -> prompt.contains("선택된 본문") && !prompt.contains("후보에서 탈락한 본문")));
		verify(search, never()).toolResult(anyString(), anyInt());
	}
}
