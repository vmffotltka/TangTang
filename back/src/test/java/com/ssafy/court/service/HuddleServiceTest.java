package com.ssafy.court.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import com.ssafy.court.agent.LawyerAgent;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.ArgumentDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Argument;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.TrialCase;

/** 작전 회의 (F11) - 양측이 다 정해야 다음 라운드, 상대가 오지 않으면 기다린 뒤 진행, 작전은 상대에게 비공개 */
class HuddleServiceTest {

	private final CaseDao cases = mock(CaseDao.class);
	private final StatementDao statements = mock(StatementDao.class);
	private final ArgumentDao arguments = mock(ArgumentDao.class);
	private final DebateService debate = mock(DebateService.class);
	private final AuthMember plaintiff = new AuthMember(7, "원고", "USER");
	private final Statement p = statement(1L, "P"), d = statement(2L, "D");
	private HuddleService huddle;
	private TrialCase trial;

	@BeforeEach
	void setUp() {
		trial = new TrialCase();
		trial.setCaseId(1L);
		trial.setStatus("ARGUING");
		trial.setCurrentRound(1);
		trial.setPlaintiffId(7L);
		trial.setDefendantId(8L);
		when(cases.lockById(1L)).thenReturn(trial);
		when(debate.roundComplete(trial)).thenReturn(true);
		when(statements.find(1L, "P")).thenReturn(p);
		when(statements.find(1L, "D")).thenReturn(d);
		when(statements.finishHuddle(anyLong(), anyInt(), any())).thenAnswer(i -> {
			Statement s = (long) i.getArgument(0) == 1L ? p : d;
			if (s.getReadyRound() >= (int) i.getArgument(1)) return 0;
			s.setReadyRound(i.getArgument(1));
			return 1;
		});
		arguedAt(LocalDateTime.now());
		huddle = new HuddleService(cases, statements, arguments, mock(LawyerAgent.class), debate, mock(TrialRecordService.class));
	}

	private void arguedAt(LocalDateTime time) {
		Argument a = new Argument();
		a.setRound(1);
		a.setSide("D");
		a.setCreatedAt(time);
		when(arguments.findByCase(1L)).thenReturn(List.of(a));
	}

	@Test
	void theNextRoundWaitsForTheOtherSideThenStarts() {
		Map<String, Object> mine = huddle.finish(1L, plaintiff, "우산이 꼭 필요했던 날을 말해 주세요.");
		assertEquals(true, mine.get("waiting"));
		verify(debate, never()).advanceAsync(anyLong());
		assertEquals(Boolean.TRUE, huddle.finish(1L, new AuthMember(8, "피고", "USER"), null).get("waiting").equals(false));
		verify(debate).advanceAsync(1L);
	}

	@Test
	void anAbsentOpponentIsNotWaitedForForever() {
		arguedAt(LocalDateTime.now().minusMinutes(5));
		assertEquals(false, huddle.finish(1L, plaintiff, null).get("waiting"));
		verify(debate).advanceAsync(1L);
	}

	@Test
	void anAiOpponentNeverMakesYouWait() {
		d.setPublicDefender(true);
		assertEquals(false, huddle.finish(1L, plaintiff, null).get("waiting"));
	}

	@Test
	void aPlanIsGivenOncePerRecess() {
		huddle.finish(1L, plaintiff, "첫 작전");
		assertThrows(ApiException.class, () -> huddle.finish(1L, plaintiff, "다른 작전"));
	}

	@Test
	void noHuddleWhileTheLawyersAreWriting() {
		when(debate.isRunning(1L)).thenReturn(true);
		assertThrows(ApiException.class, () -> huddle.finish(1L, plaintiff, null));
	}

	@Test
	void theOpponentSeesThatAPlanWasUsedButNotThePlan() {
		Argument a = new Argument();
		a.setSide("P");
		a.setInstruction("비밀 작전");
		Argument shown = HuddleService.hideOthersPlans(List.of(a), "D").get(0);
		assertNull(shown.getInstruction());
		assertTrue(shown.isInstructed());
		Argument mine = new Argument();
		mine.setSide("P");
		mine.setInstruction("비밀 작전");
		assertEquals("비밀 작전", HuddleService.hideOthersPlans(List.of(mine), "P").get(0).getInstruction());
	}

	private static Statement statement(long id, String side) {
		Statement s = new Statement();
		s.setStatementId(id);
		s.setSide(side);
		s.setConfirmed(true);
		return s;
	}
}
