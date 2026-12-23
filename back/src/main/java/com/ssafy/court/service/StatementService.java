package com.ssafy.court.service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.dao.PessimisticLockingFailureException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

import com.ssafy.court.agent.ConsultAgent;
import com.ssafy.court.agent.LawyerAgent;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.ConsultDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.StatementItem;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;

/** 진술서 생성 · 수정 · 확정 (F08), 국선변호인 진술서 (F10) */
@Service
@RequiredArgsConstructor
public class StatementService {

	private final CaseDao caseDao;
	private final StatementDao statementDao;
	private final ConsultDao consultDao;
	private final FactSlotService factSlotService;
	private final TrialRecordService recordService;
	private final ConsultAgent consultAgent;
	private final LawyerAgent lawyerAgent;
	private final DebateService debateService;
	private final TransactionTemplate transactions;

	public Map<String, Object> mine(long caseId, AuthMember me) {
		TrialCase c = recordService.requireCase(caseId);
		String side = requireSide(c, me);
		Statement s = recordService.statementWithItems(caseId, side);
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("case", c);
		m.put("side", side);
		m.put("statement", s);
		Statement other = statementDao.find(caseId, TrialRecordService.opposite(side));
		m.put("otherConfirmed", other != null && other.isConfirmed());
		m.put("opponentAgreed", other != null && other.isConfirmed() && other.isOpenToJury());
		return m;
	}

	/**
	 * AI 변호사가 상담 내용을 사실 · 주장 · 증거로 구조화한 초안.
	 * AI 를 기다리는 동안(수 초) DB 연결과 사건 잠금을 쥐지 않도록 확인 → AI → 저장으로 나누고, 저장할 때 상태를 다시 확인합니다.
	 */
	public Statement generate(long caseId, AuthMember me) {
		TrialCase c = recordService.requireCase(caseId);
		requireTrial(c);
		String side = requireSide(c, me);
		requireUnconfirmed(recordService.requirePreparing(c), side);
		List<StatementItem> items = consultAgent.draftStatement(c, side, consultDao.findBySide(caseId, side));
		inShortTx(() -> {
			requireUnconfirmed(recordService.lockPreparingCase(caseId), side);
			replaceItems(factSlotService.ensureStatement(caseId, side), items);
		});
		return recordService.statementWithItems(caseId, side);
	}

	private void requireUnconfirmed(TrialCase c, String side) {
		Statement s = statementDao.find(c.getCaseId(), side);
		if (s != null && s.isConfirmed()) throw ApiException.conflict("이미 확정된 진술서입니다.");
	}

	/** 짧은 트랜잭션 - 동시에 몰려 교착(deadlock)으로 되돌려지면 다시 시도합니다. */
	private void inShortTx(Runnable work) {
		for (int attempt = 1;; attempt++) {
			try {
				transactions.executeWithoutResult(tx -> work.run());
				return;
			} catch (PessimisticLockingFailureException e) {
				if (attempt >= 3) throw e;
			}
		}
	}

	@Transactional
	public Statement update(long caseId, AuthMember me, List<StatementItem> items) {
		TrialCase c = recordService.lockPreparingCase(caseId);
		requireTrial(c);
		String side = requireSide(c, me);
		Statement s = factSlotService.ensureStatement(caseId, side);
		if (s.isConfirmed()) throw ApiException.conflict("이미 확정된 진술서입니다.");
		if (items == null || items.isEmpty() || items.size() > 15) throw ApiException.badRequest("진술서 항목은 1~15개여야 합니다.");
		for (StatementItem item : items) {
			if (!List.of("FACT", "CLAIM", "EVIDENCE").contains(item.getItemType())) throw ApiException.badRequest("항목 유형이 올바르지 않습니다.");
			if (item.getContent() == null || item.getContent().isBlank() || item.getContent().length() > 500) throw ApiException.badRequest("항목 내용은 1~500자여야 합니다.");
			item.setContent(TextSafety.mask(item.getContent().strip()));
		}
		replaceItems(s, items);
		return recordService.statementWithItems(caseId, side);
	}

	/** 확정하면서 배심원 공개에 동의하는지도 함께 저장합니다. 양측 진술서가 모두 확정되면 변론 공방을 시작합니다. */
	@Transactional
	public Map<String, Object> confirm(long caseId, AuthMember me, boolean openToJury) {
		TrialCase c = recordService.lockPreparingCase(caseId);
		requireTrial(c);
		String side = requireSide(c, me);
		Statement s = statementDao.find(caseId, side);
		if (s == null || statementDao.findItems(s.getStatementId()).isEmpty()) throw ApiException.badRequest("진술서를 먼저 만들어 주세요.");
		if (!s.isConfirmed()) {
			statementDao.confirm(s.getStatementId());
			statementDao.updateOpenToJury(caseId, side, openToJury);
		}
		boolean started = startDebateIfReady(c);
		return Map.of("confirmed", true, "debateStarted", started);
	}

	/**
	 * 상대 없이 시작 - 초대한 상대가 아직 들어오지 않았을 때 원고가 기다리지 않고 AI 국선변호인과 재판합니다.
	 * 원고의 진술서가 확정돼 있어야 하고, AI 가 진술서를 쓰는 사이 상대가 들어오면 상대를 기다립니다.
	 */
	public Map<String, Object> startWithoutOpponent(long caseId, AuthMember me) {
		TrialCase c = recordService.requireCase(caseId);
		requireTrial(c);
		if (!"P".equals(c.sideOf(me.memberId()))) throw ApiException.forbidden("재판을 연 원고만 상대 없이 시작할 수 있습니다.");
		if (c.getDefendantId() != null) throw ApiException.conflict("상대가 이미 들어왔어요. 상대의 진술서를 기다려 주세요.");
		Statement mine = statementDao.find(caseId, "P");
		if (mine == null || !mine.isConfirmed()) throw ApiException.conflict("내 진술서를 먼저 제출하세요.");
		assign(c, true);
		debateService.startAsync(caseId);
		return Map.of("ok", true, "debateStarted", true);
	}

	/** 국선변호인 배정 (배치) - 피고 측 진술서를 AI 국선변호인이 작성 · 확정하고 변론을 시작합니다. */
	public void assignPublicDefender(TrialCase target) {
		assign(target, false);
	}

	private void assign(TrialCase target, boolean onlyIfAbsent) {
		long caseId = target.getCaseId();
		requireTrial(target);
		requireUnconfirmed(recordService.requirePreparing(recordService.requireCase(caseId)), "D");
		List<StatementItem> items = lawyerAgent.defenderStatement(target);
		inShortTx(() -> {
			TrialCase c = recordService.lockPreparingCase(caseId);
			if (onlyIfAbsent && c.getDefendantId() != null) throw ApiException.conflict("상대가 방금 들어왔어요. 상대의 진술서를 기다려 주세요.");
			requireUnconfirmed(c, "D"); // AI 가 쓰는 사이 피고가 직접 확정했으면 피고의 진술서를 씁니다
			Statement s = factSlotService.ensureStatement(caseId, "D");
			statementDao.markPublicDefender(s.getStatementId());
			replaceItems(s, items);
			statementDao.confirm(s.getStatementId());
			if (caseDao.transition(caseId, c.getStatus(), "ARGUING") == 0) {
				throw new IllegalStateException("사건 상태가 바뀌어 국선변호인을 배정하지 않았습니다: " + c.getCaseNo());
			}
		});
	}

	private boolean startDebateIfReady(TrialCase c) {
		Statement p = statementDao.find(c.getCaseId(), "P");
		Statement d = statementDao.find(c.getCaseId(), "D");
		if (p == null || d == null || !p.isConfirmed() || !d.isConfirmed()) return false;
		if (caseDao.transition(c.getCaseId(), "CONSULTING", "ARGUING") == 0) return false;
		// 양측이 배심원 공개에 동의했으면 변론부터 공개합니다 - 방청객(배심원)이 변론 중간에도 들어와 지켜볼 수 있게.
		// 투표는 그대로 변론이 끝난 뒤에 열립니다 (JuryConsentService.openDeliberation).
		if (p.isOpenToJury() && d.isOpenToJury()) caseDao.publish(c.getCaseId());
		TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
			@Override public void afterCommit() { debateService.startAsync(c.getCaseId()); }
		});
		return true;
	}

	private void replaceItems(Statement s, List<StatementItem> items) {
		// 지울 항목이 없는데 DELETE 하면 InnoDB 가 빈 구간을 잠가, 동시에 저장하는 다른 사건과 교착이 납니다.
		if (!statementDao.findItems(s.getStatementId()).isEmpty()) statementDao.deleteItems(s.getStatementId());
		int order = 0;
		for (StatementItem item : items) {
			item.setItemId(null);
			item.setStatementId(s.getStatementId());
			item.setOrderNo(order++);
			statementDao.insertItem(item);
		}
	}

	private static void requireTrial(TrialCase c) {
		if (c.isConsultationOnly()) throw ApiException.conflict("상담 전용 기록은 재판이나 진술서 제출로 진행되지 않습니다.");
	}

	static String requireSide(TrialCase c, AuthMember me) {
		String side = c.sideOf(me.memberId());
		if (side == null) throw ApiException.forbidden("사건 당사자만 사용할 수 있습니다.");
		return side;
	}
}
