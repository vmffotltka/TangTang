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
import com.ssafy.court.legal.GiftEvidence;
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

	@Test
	void giftResaleShowsTheActualRulingForEitherSideEvenOffline() {
		EvidenceDesk desk = new EvidenceDesk(mock(com.ssafy.court.dao.CaseDao.class), records, mock(IssueExtractor.class),
				laws, mock(com.ssafy.court.service.PrecedentService.class), ai, new Prompts());
		assertEquals(EvidenceDesk.Evidence.NONE, desk.of(c));
		c.setTitle("생일 선물");
		when(records.statementLines(1L, "P")).thenReturn(List.of("[사실1] 이미 있어서 중고마켓에 팔았다."));
		when(records.statementLines(1L, "D")).thenReturn(List.of("[사실1] 사용감 있는 물건을 선물했다."));
		EvidenceDesk.Evidence found = desk.of(c);
		when(evidence.of(c)).thenReturn(found);
		when(ai.call(eq("LAWYER"), any(), any())).thenThrow(new AiException("오프라인"));
		for (String side : List.of("P", "D")) {
			LawyerAgent.Draft draft = lawyer.argue(c, side, 1, null, false);
			assertTrue(draft.summary().contains(GiftEvidence.NUMBER));
			assertTrue(draft.content().contains("민법 제211조"));
			assertEquals(List.of("LAW", "COURT"), draft.grounds().stream().map(g -> g.get("type")).toList());
			assertEquals(GiftEvidence.RULING.get("url"), draft.grounds().get(1).get("url"));
		}
	}

	@Test
	void verifiedRulingIsNotConfusedWithMadeUpNumbers() {
		when(evidence.of(c)).thenReturn(new EvidenceDesk.Evidence(GiftEvidence.laws(), List.of(GiftEvidence.RULING)));
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn("{\"content\":\"대법원 2010다5878, 2010다58789, 2023 다 1234\",\"speech\":[\"원고입니다.\"]}");
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn(check("P"));
		LawyerAgent.Draft draft = lawyer.argue(c, "P", 1, null, false);
		assertTrue(draft.aiUsed());
		assertFalse(draft.content().contains("58789"));
		assertFalse(draft.content().contains("1234"));
		assertTrue(draft.summary().contains(GiftEvidence.NUMBER));
		assertFalse(GiftEvidence.matches("중고로 산 생일 선물이 마음에 들지 않는다"));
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
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn(check("D", "여러 번 - 진술은 두 번"), check("D"));
		assertEquals("피고는 한 번 불렀을 뿐입니다.", lawyer.argue(c, "D", 1, null, false).content());
		verify(ai, times(2)).call(eq("LAWYER"), any(), any());
		verify(ai, times(2)).call(eq("LAWYER_CHECK"), any(), any());
	}

	@Test
	void unsupportedCorrectionsNeverReachCourt() {
		String invented = "{\"content\":\"원고가 미리 알렸습니다.\",\"speech\":[\"피고도 동의했습니다.\"]}";
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(invented);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn(check("P", "고지와 동의가 없음"));
		var draft = lawyer.argue(c, "P", 1, null, false);
		assertFalse(draft.aiUsed());
		assertFalse(draft.content().contains("알렸습니다"));
		assertFalse(draft.summary().contains("동의했습니다"));
		verify(ai, times(3)).call(eq("LAWYER_CHECK"), any(), any());
	}

	@Test
	void missingCheckerFieldsDoNotCountAsApproval() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_P);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn("{}");
		assertFalse(lawyer.argue(c, "P", 1, null, false).aiUsed());
	}

	@Test
	void aFailedCheckDoesNotBlockTheTrial() {
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(FOR_D);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenThrow(new AiException("확인 실패"));
		assertFalse(lawyer.argue(c, "D", 1, null, false).aiUsed());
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
	void statementsReachTheLawyerWithPartyNamesInsteadOfSelfAndOther() {
		when(records.statementLines(1L, "P")).thenReturn(List.of("[사실1] 본인이 선물을 당근에 팔았다."));
		when(records.statementLines(1L, "D")).thenReturn(List.of("[사실1] 본인은 상대방에게 중고 선물을 줬다."));
		String brief = lawyer.brief(c, "D", 1, evidence.of(c));
		assertTrue(brief.contains("[사실1] 원고가 선물을 당근에 팔았다."), brief);
		assertTrue(brief.contains("[사실1] 피고는 원고에게 중고 선물을 줬다."), brief);
		assertFalse(brief.contains("본인"));
	}

	@Test
	void aDraftThatRepeatsTheEarlierRoundIsRewrittenOnce() {
		var d1 = new com.ssafy.court.domain.Argument();
		d1.setSide("D"); d1.setRound(1);
		d1.setContent("선물은 관계의 상징이므로 이를 판매하는 것은 의미를 훼손하는 행동입니다. 원고는 선물을 팔기 전 피고에게 알리지 않았습니다.");
		when(records.arguments(1L)).thenReturn(List.of(d1));
		String parrot = "{\"content\":\"선물은 관계의 상징이므로 이를 판매하는 것은 그 의미를 훼손하는 행동입니다. 원고는 선물을 팔기 전에 피고에게 알리지 않았습니다.\",\"speech\":[\"알리지 않았습니다.\"]}";
		String fresh = "{\"content\":\"상대방은 조용히 판 것이 배려였다고 했습니다. 그러나 원고는 판 사실을 끝까지 말하지 않았습니다.\",\"speech\":[\"배려였을까요?\"]}";
		when(ai.call(eq("LAWYER"), any(), any())).thenReturn(parrot, fresh);
		when(ai.call(eq("LAWYER_CHECK"), any(), any())).thenReturn(check("D"));
		assertTrue(lawyer.argue(c, "D", 2, null, false).content().startsWith("상대방은 조용히"));
		verify(ai, times(2)).call(eq("LAWYER"), any(), any());
	}

	@Test
	void onlyNearCopiesCountAsRepetition() {
		List<String> earlier = List.of("선물은 관계의 상징이므로 이를 판매하는 것은 의미를 훼손하는 행동입니다.");
		assertEquals(1, LawyerAgent.repeatedSentences("선물은 관계의 상징이라서 이를 판매하는 것은 그 의미를 훼손하는 행동입니다.", earlier).size());
		assertEquals(0, LawyerAgent.repeatedSentences("상대방은 조용히 판 것이 배려였다고 했지만 판 사실을 끝까지 숨겼습니다.", earlier).size());
		assertTrue(LawyerAgent.repeatedSentences("아무 문장이나 충분히 길게 써 봅니다.", List.of()).isEmpty());
	}

	@Test
	void speechLinesAreDroppedWholeWhenTheyDoNotFit() {
		String line = "가".repeat(100);
		assertEquals(3, LawyerAgent.lines(List.of(line, line, line, line, line), 390).split("\n").length);
	}
}
