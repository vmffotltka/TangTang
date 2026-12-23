package com.ssafy.court.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.time.LocalDateTime;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.context.ApplicationEventPublisher;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.TrialCase;

/** 당사자 사건은 양쪽이 모두 동의해야만 공개됩니다. */
class JuryConsentServiceTest {

	private static final AuthMember PLAINTIFF = new AuthMember(1, "원고", "USER");
	private static final AuthMember OUTSIDER = new AuthMember(9, "관리자", "ADMIN");

	private final CaseDao cases = mock(CaseDao.class);
	private final StatementDao statements = mock(StatementDao.class);
	private final ApplicationEventPublisher events = mock(ApplicationEventPublisher.class);
	private final JuryConsentService service = new JuryConsentService(cases, statements, events);
	private final Statement p = statement("P"), d = statement("D");
	private TrialCase trial;

	@BeforeEach
	void setUp() {
		trial = new TrialCase();
		trial.setCaseId(1L);
		trial.setType("PRIVATE");
		trial.setStatus("ARGUING");
		trial.setPlaintiffId(1L);
		trial.setDefendantId(2L);
		when(cases.lockById(1L)).thenReturn(trial);
		when(cases.findById(1L)).thenReturn(trial);
		when(statements.find(1L, "P")).thenReturn(p);
		when(statements.find(1L, "D")).thenReturn(d);
		when(statements.findByCase(1L)).thenReturn(List.of(p, d));
		when(cases.publish(1L)).thenReturn(1);
	}

	@Test
	void bothAgreeingOpensTheJury() {
		p.setOpenToJury(true);
		d.setOpenToJury(true);
		service.openDeliberation(1L);
		verify(cases).publish(1L);
		assertTrue(deadline().isAfter(LocalDateTime.now().plusHours(23)));
		verifyNoInteractions(events);
	}

	@Test
	void oneSidedConsentStaysPrivateAndIsJudgedWithoutWaiting() {
		p.setOpenToJury(true);
		service.openDeliberation(1L);
		verify(cases, never()).publish(anyLong());
		assertFalse(deadline().isAfter(LocalDateTime.now()));
		verify(events).publishEvent(new JuryConsentService.JudgeNow(1L));
	}

	@Test
	void anAppealOfAPrivateTrialIsAlsoJudgedRightAway() {
		trial.setStatus("SENTENCED");
		service.openDeliberation(1L);
		verify(events).publishEvent(new JuryConsentService.JudgeNow(1L));
	}

	@Test
	void closedTrialsAreNeitherPublishedNorJudged() {
		trial.setStatus("CLOSED");
		service.openDeliberation(1L);
		verify(cases, never()).startDeliberation(anyLong(), any());
		verifyNoInteractions(events);
	}

	@Test
	void eitherPartyCanTakeAPublishedTrialBack() {
		trial.setType("PUBLIC");
		trial.setStatus("DELIBERATING");
		service.change(1L, PLAINTIFF, false);
		verify(cases).unpublish(1L);
		verify(statements).updateOpenToJury(1L, "P", false);
		verify(events).publishEvent(new JuryConsentService.JudgeNow(1L));
	}

	@Test
	void takingBackASentencedTrialDoesNotJudgeItAgain() {
		trial.setType("PUBLIC");
		trial.setStatus("SENTENCED");
		service.change(1L, PLAINTIFF, false);
		verify(cases).unpublish(1L);
		verifyNoInteractions(events);
	}

	@Test
	void consentIsOnlyForPartiesAndOnlyBeforeTheDebateEnds() {
		assertEquals(403, assertThrows(ApiException.class, () -> service.change(1L, OUTSIDER, true)).getStatus());
		trial.setStatus("JUDGING");
		assertEquals(409, assertThrows(ApiException.class, () -> service.change(1L, PLAINTIFF, true)).getStatus());
		trial.setStatus("CONSULTING");
		p.setConfirmed(false);
		assertEquals(409, assertThrows(ApiException.class, () -> service.change(1L, PLAINTIFF, true)).getStatus());
		verify(statements, never()).updateOpenToJury(anyLong(), any(), anyBoolean());
	}

	@Test
	void theOpponentsChoiceIsHiddenUntilTheyHaveSubmitted() {
		d.setOpenToJury(true);
		d.setConfirmed(false);
		assertEquals(false, JuryConsentService.view(trial, "P", List.of(p, d)).get("opponentAgreed"));
	}

	@Test
	void creatorClosesVotingWithoutRevokingPublication() {
		trial.setType("PUBLIC");
		trial.setStatus("DELIBERATING");
		trial.setVoteDeadline(LocalDateTime.now().plusHours(24));
		assertEquals(403, assertThrows(ApiException.class, () -> service.closeVote(1L, new AuthMember(2, "피고", "USER"), false)).getStatus());
		assertEquals(403, assertThrows(ApiException.class, () -> service.closeVote(1L, OUTSIDER, false)).getStatus());
		LocalDateTime soon = service.closeVote(1L, PLAINTIFF, true);
		assertTrue(soon.isAfter(LocalDateTime.now().plusSeconds(55)) && !soon.isAfter(LocalDateTime.now().plusMinutes(1)));
		trial.setVoteDeadline(soon);
		assertEquals(soon, service.closeVote(1L, PLAINTIFF, true));
		verify(events).publishEvent(new JuryConsentService.VoteClosing(1L, soon, true));
		verifyNoMoreInteractions(events);
		LocalDateTime end = service.closeVote(1L, PLAINTIFF, false);
		assertFalse(end.isAfter(LocalDateTime.now()));
		verify(cases).updateVoteDeadline(1L, end);
		verify(cases, never()).unpublish(1L);
		trial.setVoteDeadline(end);
		assertEquals(409, assertThrows(ApiException.class, () -> service.closeVote(1L, PLAINTIFF, false)).getStatus());
		verify(events).publishEvent(new JuryConsentService.JudgeNow(1L));
	}

	@Test
	void scheduledJudgmentOnlyRunsForTheSameExpiredVote() {
		trial.setStatus("DELIBERATING");
		LocalDateTime end = LocalDateTime.now().minusSeconds(1);
		var event = new JuryConsentService.VoteClosing(1L, end, true);
		trial.setVoteDeadline(end.plusDays(1));
		service.judgeIfDue(event);
		verifyNoInteractions(events);
		trial.setVoteDeadline(end);
		service.judgeIfDue(event);
		verify(events).publishEvent(new JuryConsentService.JudgeNow(1L));
	}

	private LocalDateTime deadline() {
		ArgumentCaptor<LocalDateTime> at = ArgumentCaptor.forClass(LocalDateTime.class);
		verify(cases).startDeliberation(eq(1L), at.capture());
		return at.getValue();
	}

	@Test
	void whenTheSecondPartyAgreesMidDebateSpectatorsCanWatch() {
		d.setOpenToJury(true);
		p.setOpenToJury(true); // 저장 뒤의 상태 (updateOpenToJury 는 목이라 직접 맞춥니다)
		service.change(1L, PLAINTIFF, true);
		verify(cases).publish(1L);
	}

	@Test
	void oneSidedConsentMidDebateStaysPrivate() {
		p.setOpenToJury(true);
		service.change(1L, PLAINTIFF, true);
		verify(cases, never()).publish(anyLong());
	}

	private static Statement statement(String side) {
		Statement s = new Statement();
		s.setSide(side);
		s.setConfirmed(true);
		return s;
	}
}
