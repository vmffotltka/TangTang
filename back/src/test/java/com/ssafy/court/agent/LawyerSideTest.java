package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.Map;
import java.util.Set;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.service.TrialRecordService;
import com.ssafy.court.tool.LawyerTools;

/** 변호사가 끝까지 자기 의뢰인 편인지, 기록에 없는 말과 지어낸 근거를 남기지 않는지 */
class LawyerSideTest {

	private static final String FOR_P = "{\"content\":\"원고의 권리를 인정해 주십시오.\",\"speech\":[\"원고가 옳습니다.\"]}";
	private static final String FOR_D = "{\"content\":\"피고의 손을 들어 주십시오.\",\"speech\":[\"피고가 옳습니다.\"]}";
	private static final String FIXED = "{\"content\":\"피고는 한 번 불렀을 뿐입니다.\",\"speech\":[\"한 번입니다.\"]}";

	private final AiGateway ai = mock(AiGateway.class);
	private final TrialRecordService records = mock(TrialRecordService.class);
	private final LegalSearchService laws = mock(LegalSearchService.class);
	private final EvidenceDesk evidence = mock(EvidenceDesk.class);
	private final TrialCase c = new TrialCase();
	private LawyerAgent lawyer;

	@BeforeEach
	void setUp() {
		c.setCaseId(1L);
		c.setCaseNo("T-1");
		c.setTitle("닭다리");
		c.setSummary("닭다리를 혼자 먹었습니다");
		c.setCategory("음식");
		when(laws.lawNames()).thenReturn(Set.of("민법"));
		when(records.statementLines(eq(1L), any())).thenReturn(List.of("[사실1] 두 번 불렀다."));
		when(evidence.of(any())).thenReturn(new EvidenceDesk.Evidence(
				List.of(Map.of("ref", "민법 제609조", "title", "사용대차의 의의", "plain", "빌린 물건은 돌려줘야 합니다.", "content", "제609조(사용대차의 의의) ...")),
				List.of(Map.of("caseNo", "2026가소7", "caseId", 7, "title", "우산", "plain", "빌린 우산은 돌려줘야 한다고 판결했습니다."))));
		lawyer = new LawyerAgent(ai, new Prompts(), mock(LawyerTools.class), records, laws, evidence);
	}

	private static String check(String side, String... unsupported) {
		return "{\"side\":\"" + side + "\",\"unsupported\":[" + String.join(",", List.of(unsupported).stream().map(u -> "\"" + u + "\"").toList()) + "]}";
	}

	@Test
	void aDraftForTheOpponentIsWrittenAgain() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_P, FOR_D);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn(check("P"), check("D"));
		assertTrue(lawyer.argue(c, "D", 2, null, false).content().startsWith("피고의 손"));
	}

	@Test
	void neverPublishesTheOpponentsSideEvenIfTheModelKeepsFailing() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_P);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn(check("P"));
		LawyerAgent.Draft draft = lawyer.argue(c, "D", 3, null, false);
		assertFalse(draft.aiUsed());
		assertFalse(draft.content().contains("원고의 권리"));
		verify(ai, times(3)).call(eq("LAWYER"), any(), any());
	}

	@Test
	void inventedFactsAreSentBackOnceWithTheCheckersNotes() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_D, FIXED);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn(check("D", "여러 번 - 진술은 두 번"));
		assertEquals("피고는 한 번 불렀을 뿐입니다.", lawyer.argue(c, "D", 1, null, false).content());
		verify(ai, times(2)).call(eq("LAWYER"), any(), any());
		verify(ai, times(1)).call(eq("LAWYER_CHECK"), any(), any());
	}

	@Test
	void aFailedCheckDoesNotBlockTheTrial() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_D);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenThrow(new AiException("확인 실패"));
		assertTrue(lawyer.argue(c, "D", 1, null, false).aiUsed());
	}

	@Test
	void onlyCitedEvidenceBecomesAGroundAndMadeUpCitationsAreRemoved() {
		String answer = "{\"content\":\"민법 제609조를 보시죠. 민법 제999조와 2026가소7, 2026가소99 도 같습니다.\",\"speech\":[\"민법 제609조는 빌린 물건을 돌려주라고 합니다.\"]}";
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(answer);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn(check("P"));
		LawyerAgent.Draft d = lawyer.argue(c, "P", 1, null, false);
		assertFalse(d.content().contains("제999조"));
		assertFalse(d.content().contains("2026가소99"));
		assertTrue(d.content().contains("비슷한 사건"));
		assertEquals(List.of("민법 제609조", "2026가소7"), d.grounds().stream().map(g -> g.get("ref")).toList());
		assertEquals("빌린 물건은 돌려줘야 합니다.", d.grounds().get(0).get("plain"));
	}

	@Test
	void theOtherSidesArgumentOfTheSameRoundIsNotShown() {
		var p1 = new com.ssafy.court.domain.Argument();
		p1.setSide("P"); p1.setRound(1); p1.setContent("원고 1라운드");
		var p2 = new com.ssafy.court.domain.Argument();
		p2.setSide("P"); p2.setRound(2); p2.setContent("원고 2라운드");
		when(records.arguments(1L)).thenReturn(List.of(p1, p2));
		String brief = lawyer.brief(c, "D", 2, evidence.of(c));
		assertTrue(brief.contains("원고 1라운드"));
		assertFalse(brief.contains("원고 2라운드"));
	}

	@Test
	void speechLinesAreDroppedWholeWhenTheyDoNotFit() {
		String line = "가".repeat(100);
		assertEquals(3, LawyerAgent.lines(List.of(line, line, line, line, line), 390).split("\n").length);
	}
}
