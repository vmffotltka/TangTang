package com.ssafy.court.service;

import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CompletionException;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.stream.Collectors;

import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

import com.ssafy.court.agent.LawyerAgent;
import com.ssafy.court.common.JsonUtil;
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
 * 라운드 1은 진술서가 모두 확정되면 바로(비동기, NF07), 2 · 3 라운드는 양측이 작전 회의(F11, HuddleService)를 마치거나
 * 국선변호인 배정 Job(10분마다)이 라운드 간격이 지난 사건을 진행합니다.
 * 한 라운드의 양측 변론은 동시에 씁니다 - 서로 같은 라운드 변론을 보지 않으니 나중에 쓰는 쪽이 유리하지 않고(NF01), 기다리는 시간도 절반입니다.
 * 3라운드가 끝나면 배심원 심리(DELIBERATING)로, 공개에 동의하지 않은 사건은 바로 판결로 넘어갑니다 (JuryConsentService).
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
	private final JuryConsentService juryConsent;
	/** 지금 이 서버가 변론을 만들고 있는 사건 - 버튼을 연달아 누르거나 배치와 겹쳐도 한 번만 진행합니다. */
	private final Set<Long> running = ConcurrentHashMap.newKeySet();
	/**
	 * 양측 변론을 동시에 쓰는 데만 씁니다 - 변론 스레드 풀 안에서 같은 풀을 기다리면 몰릴 때 서로 막히므로 따로 둡니다.
	 * 스레드는 AI 응답을 기다리며 쉬고, 일이 없으면 60초 뒤 사라집니다.
	 */
	private static final ExecutorService WRITERS = Executors.newCachedThreadPool(r -> {
		Thread t = new Thread(r, "lawyer-writer");
		t.setDaemon(true);
		return t;
	});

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

	/** 이 사건의 변론을 지금 만들고 있는지 */
	public boolean isRunning(long caseId) {
		return running.contains(caseId);
	}

	/** 다음 라운드 하나를 진행합니다. 이미 만들고 있거나 다른 실행이 먼저 선점했으면 false. */
	public boolean advance(long caseId) {
		if (!running.add(caseId)) return false;
		try {
			return advanceOnce(caseId);
		} finally {
			running.remove(caseId);
		}
	}

	/** 지금 진행하면 만들 라운드. 양측 변론이 다 있어야 다음으로 가고, 하나라도 비었으면(생성 중 서버가 꺼진 경우) 같은 라운드를 마저 채웁니다. */
	public int upcomingRound(TrialCase c) {
		return c.getCurrentRound() > 0 && finishedSides(c).size() < 2 ? c.getCurrentRound() : c.getCurrentRound() + 1;
	}

	private Set<String> finishedSides(TrialCase c) {
		return argumentDao.findByCase(c.getCaseId()).stream().filter(a -> a.getRound() == c.getCurrentRound())
				.map(Argument::getSide).collect(Collectors.toSet());
	}

	private boolean advanceOnce(long caseId) {
		TrialCase c = caseDao.findById(caseId);
		if (c == null || !"ARGUING".equals(c.getStatus())) return false;
		Set<String> done = finishedSides(c);
		int round = upcomingRound(c);
		boolean resume = round == c.getCurrentRound();
		if (round > 3) { // 최종변론까지 끝났는데 심리로 못 넘어간 사건 (마지막 저장 직후 서버가 꺼진 경우)
			openDeliberation(c);
			return true;
		}
		if (!resume && caseDao.claimRound(caseId, round - 1, round) == 0) return false;
		lawyerAgent.prepare(c);
		List<String> sides = new ArrayList<>();
		List<CompletableFuture<Argument>> writing = new ArrayList<>();
		for (String side : new String[] { "P", "D" }) {
			if (resume && done.contains(side)) continue;
			sides.add(side);
			writing.add(CompletableFuture.supplyAsync(() -> write(c, side, round), WRITERS));
		}
		RuntimeException failed = null;
		for (int i = 0; i < writing.size(); i++) { // 먼저 끝난 쪽이 실패해도 다른 쪽은 저장합니다
			Argument a;
			try {
				a = writing.get(i).join();
			} catch (CompletionException e) {
				if (failed == null) failed = e.getCause() instanceof RuntimeException r ? r : e;
				continue;
			}
			Statement s = statementDao.find(caseId, sides.get(i));
			Boolean saved = transactions.execute(tx -> {
				TrialCase current = caseDao.lockById(caseId);
				if (current == null || !"ARGUING".equals(current.getStatus())) return false;
				argumentDao.upsert(a);
				if (a.getInstruction() != null && s != null) statementDao.useInstruction(s.getStatementId());
				return true;
			});
			if (!Boolean.TRUE.equals(saved)) return false;
		}
		if (failed != null) {
			log.warn("[변론] 사건 {} {}라운드가 중간에 멈춤 - 다음 실행에서 빈 쪽부터 이어서 만듭니다.", c.getCaseNo(), round);
			throw failed;
		}
		if (round == 3) openDeliberation(c);
		return true;
	}

	private Argument write(TrialCase c, String side, int round) {
		Statement s = statementDao.find(c.getCaseId(), side);
		String instruction = s != null && s.getInstruction() != null && !s.isInstructionUsed() ? s.getInstruction() : null;
		LawyerAgent.Draft draft = lawyerAgent.argue(c, side, round, instruction, s != null && s.isPublicDefender());
		Argument a = new Argument();
		a.setCaseId(c.getCaseId());
		a.setSide(side);
		a.setRound(round);
		a.setContent(draft.content());
		a.setSummary(draft.summary());
		a.setGroundsJson(draft.grounds() == null || draft.grounds().isEmpty() ? null : JsonUtil.write(draft.grounds()));
		a.setInstruction(instruction);
		return a;
	}

	private void openDeliberation(TrialCase c) {
		juryConsent.openDeliberation(c.getCaseId());
		log.info("[변론] 사건 {} 변론 종결", c.getCaseNo());
	}

	/** 이번 라운드 양측 변론이 다 나왔는지 (다음 라운드를 열 수 있는 상태) */
	public boolean roundComplete(TrialCase c) {
		return c.getCurrentRound() > 0 && finishedSides(c).size() == 2;
	}
}
