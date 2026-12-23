package com.ssafy.court.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.List;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

import com.ssafy.court.agent.ConsultAgent;
import com.ssafy.court.agent.LawyerAgent;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.ConsultDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.StatementItem;
import com.ssafy.court.domain.TrialCase;

/** 양측이 배심원 공개에 동의하면 변론이 시작될 때부터 공개 - 방청객이 변론 중간에도 들어올 수 있게 */
class StatementPublishTest {

	private static final AuthMember DEFENDANT = new AuthMember(2, "피고", "USER");

	private final CaseDao cases = mock(CaseDao.class);
	private final StatementDao statements = mock(StatementDao.class);
	private final TrialRecordService records = mock(TrialRecordService.class);
	private final StatementService service = new StatementService(cases, statements, mock(ConsultDao.class),
			mock(FactSlotService.class), records, mock(ConsultAgent.class), mock(LawyerAgent.class), mock(DebateService.class),
			mock(TransactionTemplate.class));
	private final Statement p = statement("P", 10L), d = statement("D", 11L);

	@BeforeEach
	void setUp() {
		TransactionSynchronizationManager.initSynchronization();
		TrialCase trial = new TrialCase();
		trial.setCaseId(1L);
		trial.setType("PRIVATE");
		trial.setStatus("CONSULTING");
		trial.setPlaintiffId(1L);
		trial.setDefendantId(2L);
		when(records.lockPreparingCase(1L)).thenReturn(trial);
		when(statements.find(1L, "P")).thenReturn(p);
		when(statements.find(1L, "D")).thenReturn(d);
		when(statements.findItems(anyLong())).thenReturn(List.of(StatementItem.of("FACT", null, "사실")));
		// 확정 · 공개 동의 저장을 목 객체에도 반영합니다
		doAnswer(i -> { d.setConfirmed(true); return 1; }).when(statements).confirm(11L);
		doAnswer(i -> { d.setOpenToJury(i.getArgument(2)); return 1; }).when(statements).updateOpenToJury(eq(1L), eq("D"), anyBoolean());
		when(cases.transition(1L, "CONSULTING", "ARGUING")).thenReturn(1);
		p.setConfirmed(true);
	}

	@AfterEach
	void tearDown() {
		TransactionSynchronizationManager.clearSynchronization();
	}

	@Test
	void bothAgreedTrialsArePublicFromTheFirstRound() {
		p.setOpenToJury(true);
		assertEquals(true, service.confirm(1L, DEFENDANT, true).get("debateStarted"));
		verify(cases).publish(1L);
	}

	@Test
	void ifEitherSideDeclinedTheDebateStaysPrivate() {
		p.setOpenToJury(true);
		service.confirm(1L, DEFENDANT, false);
		verify(cases, never()).publish(anyLong());
	}

	private static Statement statement(String side, long id) {
		Statement s = new Statement();
		s.setStatementId(id);
		s.setSide(side);
		return s;
	}
}
