package com.ssafy.court.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DeadlockLoserDataAccessException;
import org.springframework.transaction.support.AbstractPlatformTransactionManager;
import org.springframework.transaction.support.DefaultTransactionStatus;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

import com.ssafy.court.agent.ConsultAgent;
import com.ssafy.court.agent.LawyerAgent;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.dao.*;
import com.ssafy.court.domain.*;

/** 여러 재판 · 여러 사용자가 동시에 쓸 때 지켜야 할 것 (NF07) */
class ConcurrentTrialTest {

	private final CaseDao cases = mock(CaseDao.class);
	private final ArgumentDao arguments = mock(ArgumentDao.class);
	private final LawyerAgent lawyer = mock(LawyerAgent.class);
	private final List<Argument> saved = new ArrayList<>();
	private final TransactionTemplate tx = new TransactionTemplate(new NoDbTransactions());
	private final JuryConsentService juryConsent = mock(JuryConsentService.class);
	private DebateService debate;
	private TrialCase trial;

	@BeforeEach
	void setUp() {
		trial = arguing(1L);
		when(cases.findById(1L)).thenReturn(trial);
		when(cases.lockById(1L)).thenReturn(trial);
		when(cases.claimRound(eq(1L), anyInt(), anyInt())).thenAnswer(i -> {
			if (trial.getCurrentRound() != (int) i.getArgument(1)) return 0;
			trial.setCurrentRound(i.getArgument(2));
			return 1;
		});
		when(arguments.findByCase(1L)).thenAnswer(i -> List.copyOf(saved));
		when(arguments.upsert(any())).thenAnswer(i -> saved.add(i.getArgument(0)) ? 1 : 0);
		when(lawyer.argue(any(), any(), anyInt(), any(), anyBoolean())).thenReturn(new LawyerAgent.Draft("변론", "요약", true));
		debate = new DebateService(cases, mock(StatementDao.class), arguments, lawyer, tx, juryConsent);
	}

	@Test
	void repeatedClicksWhileWritingDoNotSkipARound() throws Exception {
		CountDownLatch writing = new CountDownLatch(1), finish = new CountDownLatch(1);
		when(lawyer.argue(any(), any(), anyInt(), any(), anyBoolean())).thenAnswer(i -> {
			writing.countDown();
			finish.await(5, TimeUnit.SECONDS);
			return new LawyerAgent.Draft("변론", "요약", true);
		});
		Thread first = new Thread(() -> debate.advance(1L));
		first.start();
		assertTrue(writing.await(5, TimeUnit.SECONDS));
		assertTrue(debate.isRunning(1L));
		assertFalse(debate.advance(1L));
		assertFalse(debate.advance(1L));
		finish.countDown();
		first.join(5000);
		assertEquals(1, trial.getCurrentRound());
		assertEquals(List.of("1P", "1D"), rounds());
		assertFalse(debate.isRunning(1L));
	}

	@Test
	void aRoundInterruptedHalfwayIsFinishedBeforeTheNextOne() {
		when(lawyer.argue(any(), eq("D"), eq(1), any(), anyBoolean())).thenThrow(new IllegalStateException("AI 끊김"))
				.thenReturn(new LawyerAgent.Draft("변론", "요약", true));
		assertThrows(IllegalStateException.class, () -> debate.advance(1L));
		assertTrue(debate.advance(1L));
		assertEquals(1, trial.getCurrentRound());
		assertEquals(List.of("1P", "1D"), rounds());
		assertTrue(debate.advance(1L));
		assertTrue(debate.advance(1L));
		assertEquals(List.of("1P", "1D", "2P", "2D", "3P", "3D"), rounds());
		verify(juryConsent, times(1)).openDeliberation(1L);
	}

	@Test
	void statementAiRunsWithoutHoldingATransactionAndRetriesADeadlock() {
		StatementDao statements = mock(StatementDao.class);
		TrialRecordService records = mock(TrialRecordService.class);
		FactSlotService facts = mock(FactSlotService.class);
		ConsultAgent agent = mock(ConsultAgent.class);
		trial.setStatus("CONSULTING");
		trial.setType("PRIVATE");
		trial.setPlaintiffId(7L);
		Statement s = new Statement();
		s.setStatementId(3L);
		when(records.requireCase(1L)).thenReturn(trial);
		when(records.requirePreparing(trial)).thenReturn(trial);
		when(records.lockPreparingCase(1L)).thenReturn(trial);
		when(facts.ensureStatement(1L, "P")).thenThrow(new DeadlockLoserDataAccessException("교착", null)).thenReturn(s);
		when(agent.draftStatement(any(), any(), any())).thenAnswer(i -> {
			assertFalse(TransactionSynchronizationManager.isActualTransactionActive());
			return List.of(StatementItem.of("FACT", null, "사실"));
		});
		new StatementService(cases, statements, mock(ConsultDao.class), facts, records, agent, lawyer, debate, tx)
				.generate(1L, new AuthMember(7, "원고", "USER"));
		verify(agent, times(1)).draftStatement(any(), any(), any()); // 다시 시도해도 AI 는 한 번만
		verify(statements, times(1)).insertItem(any());
		verify(statements, never()).deleteItems(anyLong()); // 지울 게 없으면 DELETE 로 빈 구간을 잠그지 않습니다
	}

	@Test
	void bothSidesOfARoundAreWrittenAtTheSameTime() throws Exception {
		CountDownLatch both = new CountDownLatch(2);
		when(lawyer.argue(any(), any(), anyInt(), any(), anyBoolean())).thenAnswer(i -> {
			both.countDown();
			assertTrue(both.await(5, TimeUnit.SECONDS), "한쪽이 끝나기를 기다리지 않고 함께 씁니다");
			return new LawyerAgent.Draft("변론", "요약", true);
		});
		assertTrue(debate.advance(1L));
		assertEquals(List.of("1P", "1D"), rounds());
	}

	private List<String> rounds() {
		return saved.stream().map(a -> a.getRound() + a.getSide()).toList();
	}

	private static TrialCase arguing(long id) {
		TrialCase c = new TrialCase();
		c.setCaseId(id);
		c.setStatus("ARGUING");
		c.setCurrentRound(0);
		return c;
	}

	private static class NoDbTransactions extends AbstractPlatformTransactionManager {
		@Override protected Object doGetTransaction() { return new Object(); }
		@Override protected void doBegin(Object t, org.springframework.transaction.TransactionDefinition d) { }
		@Override protected void doCommit(DefaultTransactionStatus s) { }
		@Override protected void doRollback(DefaultTransactionStatus s) { }
	}
}
