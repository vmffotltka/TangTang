package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.Set;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.service.TrialRecordService;
import com.ssafy.court.tool.LawyerTools;

/** 변호사가 끝까지 자기 의뢰인 편인지 (실제 모델이 상대 변론을 베껴 상대 편을 든 일이 있었습니다) */
class LawyerSideTest {

	private static final String FOR_P = "{\"content\":\"원고의 권리를 인정해 주십시오.\",\"summary\":[\"원고가 옳습니다.\"]}";
	private static final String FOR_D = "{\"content\":\"피고의 손을 들어 주십시오.\",\"summary\":[\"피고가 옳습니다.\"]}";

	private final AiGateway ai = mock(AiGateway.class);
	private final TrialRecordService records = mock(TrialRecordService.class);
	private final LegalSearchService laws = mock(LegalSearchService.class);
	private final TrialCase c = new TrialCase();
	private LawyerAgent lawyer;

	@BeforeEach
	void setUp() {
		c.setCaseId(1L);
		c.setCaseNo("T-1");
		c.setTitle("닭다리");
		c.setCategory("음식");
		when(laws.lawNames()).thenReturn(Set.of());
		when(records.statementLines(1L, "D")).thenReturn(List.of("[사실1] 두 번 불렀다."));
		lawyer = new LawyerAgent(ai, new Prompts(), mock(LawyerTools.class), records, laws);
	}

	@Test
	void aDraftForTheOpponentIsWrittenAgain() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_P, FOR_D);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn("P", "D");
		assertTrue(lawyer.argue(c, "D", 2, null, false).content().startsWith("피고의 손"));
	}

	@Test
	void neverPublishesTheOpponentsSideEvenIfTheModelKeepsFailing() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_P);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn("P");
		LawyerAgent.Draft draft = lawyer.argue(c, "D", 3, null, false);
		assertFalse(draft.aiUsed());
		assertFalse(draft.content().contains("원고의 권리"));
		verify(ai, times(3)).call(eq("LAWYER"), any(), any());
	}

	@Test
	void aFailedCheckDoesNotBlockTheTrial() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_D);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenThrow(new AiException("확인 실패"));
		assertTrue(lawyer.argue(c, "D", 1, null, false).aiUsed());
	}
}
