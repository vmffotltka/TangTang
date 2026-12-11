package com.ssafy.court.service;

import java.time.LocalDateTime;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import com.ssafy.court.agent.LawyerAgent;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.ArgumentDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Argument;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 변론 공방 (F09) - 양측 AI 변호사가 모두진술 → 반박 → 최종변론 3라운드를 주고받습니다.
 * 라운드 1은 진술서가 모두 확정되면 바로(비동기, NF07), 2 · 3 라운드는 당사자의 [다음 라운드] 요청이나
 * 국선변호인 배정 Job(10분마다)이 라운드 간격이 지난 사건을 진행합니다. 그 사이에 보충 지시(F11)를 받습니다.
 * 3라운드가 끝나면 배심원 심리(DELIBERATING)로 넘어갑니다.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class DebateService {

	private final CaseDao caseDao;
	private final StatementDao statementDao;
	private final ArgumentDao argumentDao;
	private final LawyerAgent lawyerAgent;
	private final TransactionTemplate transactions;

	@Value("${court.trial.vote-hours:24}")
	private int voteHours;

	@Async
	public void startAsync(long caseId) {
		try {
			advance(caseId);
		} catch (RuntimeException e) {
			log.error("[변론] 사건 {} 1라운드 생성 실패 - 배치가 다시 진행합니다.", caseId, e);
		}
	}

	@Async
	public void advanceAsync(long caseId) {
		try {
			advance(caseId);
		} catch (RuntimeException e) {
			log.error("[변론] 사건 {} 라운드 진행 실패", caseId, e);
		}
	}

	/** 다음 라운드 하나를 진행합니다. 다른 실행이 먼저 선점했으면 false. */
	public boolean advance(long caseId) {
		TrialCase c = caseDao.findById(caseId);
		if (c == null || !"ARGUING".equals(c.getStatus()) || c.getCurrentRound() >= 3) return false;
		int round = c.getCurrentRound() + 1;
		if (caseDao.claimRound(caseId, round - 1, round) == 0) return false;
		try {
			for (String side : new String[] { "P", "D" }) {
				Statement s = statementDao.find(caseId, side);
				String instruction = null;
				if (s != null && s.getInstruction() != null && !s.isInstructionUsed()) {
					instruction = s.getInstruction();
					statementDao.useInstruction(s.getStatementId());
				}
				LawyerAgent.Draft draft = lawyerAgent.argue(c, side, round, instruction, s != null && s.isPublicDefender());
				Argument a = new Argument();
				a.setCaseId(caseId);
				a.setSide(side);
				a.setRound(round);
				a.setContent(draft.content());
				a.setSummary(draft.summary());
				a.setInstruction(instruction);
				Boolean saved = transactions.execute(tx -> {
					TrialCase current = caseDao.lockById(caseId);
					if (current == null || !"ARGUING".equals(current.getStatus())) return false;
					argumentDao.upsert(a);
					return true;
				});
				if (!Boolean.TRUE.equals(saved)) return false;
			}
		} catch (RuntimeException e) {
			caseDao.claimRound(caseId, round, round - 1); // 되돌려 다음 실행에서 재시도
			throw e;
		}
		if (round == 3) {
			caseDao.startDeliberation(caseId, LocalDateTime.now().plusHours(voteHours));
			log.info("[변론] 사건 {} 변론 종결 → 배심원 심리", c.getCaseNo());
		}
		return true;
	}

	/** 보충 지시 (F11) - 라운드 사이에 당사자가 1회 */
	@Transactional
	public void instruct(TrialCase c, String side, String instruction) {
		c = caseDao.lockById(c.getCaseId());
		if (c == null) throw ApiException.notFound("사건");
		if (!"ARGUING".equals(c.getStatus()) || c.getCurrentRound() >= 3) throw ApiException.conflict("변론 공방 중에만 보충 지시를 할 수 있습니다.");
		Statement s = statementDao.find(c.getCaseId(), side);
		if (s == null || statementDao.saveInstruction(s.getStatementId(), instruction.strip()) == 0) {
			throw ApiException.conflict("보충 지시는 사건당 한 번만 할 수 있습니다.");
		}
	}
}
