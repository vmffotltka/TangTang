package com.ssafy.court.service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.transaction.support.TransactionTemplate;

import com.ssafy.court.agent.JudgeAgent;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.dao.VoteDao;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.domain.Verdict;
import com.ssafy.court.planner.JudgePlanner;
import com.ssafy.court.planner.JudgePlanner.Plan;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * AI 판결 (F13) · 선고 (F14) · 항소 (F17).
 * 판결 확정 Job 이 투표 마감 사건마다 judge() 를 부르고, 배심원이 없는 비공개 사건은 변론이 끝나는 대로 판결합니다. 실패하면 "휴정"으로 두고 다음 실행에서 재시도합니다 (NF08).
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class VerdictService {

	private final CaseDao caseDao;
	private final VerdictDao verdictDao;
	private final VoteDao voteDao;
	private final JudgePlanner planner;
	private final JudgeAgent judgeAgent;
	private final AiGateway ai;
	private final TrialRecordService recordService;
	private final com.ssafy.court.dao.AppealDao appealDao;
	private final TransactionTemplate transactions;
	private final JuryConsentService juryConsent;
	private final RankingService rankingService;

	/** 비공개 사건은 배심원을 기다리지 않고 바로 판결합니다. 실패하면 휴정으로 두고 판결 확정 Job 이 다시 시도합니다. */
	@Async
	@TransactionalEventListener(fallbackExecution = true)
	public void judgeNow(JuryConsentService.JudgeNow event) {
		try {
			judge(event.caseId());
		} catch (RuntimeException e) {
			log.warn("[판결] 사건 {} 바로 판결하지 못함 - 판결 확정 Job 이 이어받습니다: {}", event.caseId(), e.getMessage());
		}
	}

	/** 판결 → 배심원 집계와 비교 → 선고. 반환: 저장한 판결문 */
	public Verdict judge(long caseId) {
		TrialCase c = recordService.requireCase(caseId);
		String from = c.getStatus();
		if (!List.of("DELIBERATING", "RECESS").contains(from) || caseDao.transition(caseId, from, "JUDGING") == 0) {
			throw new IllegalStateException("판결할 수 없는 상태입니다: " + from);
		}
		try {
			Verdict first = verdictDao.find(caseId, 1);
			int instance = first != null && appealDao.findByCase(caseId) != null ? 2 : 1;
			Plan plan = planner.plan(c);
			JudgeAgent.Judgement j = ai.isAvailable() ? judgeAgent.judge(c, plan, instance == 2 ? first : null) : judgeAgent.fallback(c, plan);

			Map<String, Integer> tally = tally(caseId);
			String jury = majority(tally);
			Verdict v = new Verdict();
			v.setCaseId(caseId);
			v.setInstance(instance);
			v.setRuling(j.ruling());
			v.setOrderText(j.orderText());
			v.setReason(j.reasonJson());
			v.setPenalty(TextSafety.scrub(j.penalty()));
			v.setCitedPrecedents(JsonUtil.write(j.citedPrecedents()));
			v.setCitedLaws(JsonUtil.write(j.citedLaws()));
			v.setPublicStats(j.publicStatsJson());
			v.setPlannerTrace(JsonUtil.write(Map.of("trace", plan.trace(), "aiUsed", j.aiUsed())));
			v.setJuryResult(jury);
			v.setJuryP(tally.get("P"));
			v.setJuryD(tally.get("D"));
			v.setJurySettle(tally.get("SETTLE"));
			v.setIsMatched(jury == null ? null : jury.equals(j.ruling()));
			saveAndSentence(v);
			log.info("[선고] {} {}심 - AI {} / 민심 {}", c.getCaseNo(), instance, j.ruling(), jury);
			if (instance == 1 && jury != null) settleJurors(caseId);
			return v;
		} catch (RuntimeException e) {
			caseDao.recess(caseId);
			log.warn("[판결] {} 휴정 처리: {}", c.getCaseNo(), e.getMessage());
			throw e instanceof AiException ? e : new AiException("판결 실패: " + e.getMessage(), e);
		}
	}

	/** 배심원 Elo 와 AI·배심원 일치율을 선고하자마자 정산합니다 - 판결 화면과 랭킹에 바로 보이게. 실패하면 랭킹 정산 Job 이 이어받습니다. */
	private void settleJurors(long caseId) {
		try {
			rankingService.settleElo(caseDao.findById(caseId));
			rankingService.refreshMatchStats();
		} catch (RuntimeException e) {
			log.warn("[선고] 사건 {} Elo 즉시 정산 실패 - 랭킹 정산 Job 이 이어받습니다: {}", caseId, e.getMessage());
		}
	}

	private void saveAndSentence(Verdict v) {
		transactions.executeWithoutResult(tx -> {
			TrialCase current = caseDao.lockById(v.getCaseId());
			if (current == null || !"JUDGING".equals(current.getStatus())) throw ApiException.conflict("재판이 종료되어 판결을 저장하지 않았습니다.");
			verdictDao.insert(v);
			caseDao.sentence(v.getCaseId());
		});
	}

	private Map<String, Integer> tally(long caseId) {
		Map<String, Integer> t = new LinkedHashMap<>(Map.of("P", 0, "D", 0, "SETTLE", 0));
		for (Map<String, Object> row : voteDao.tally(caseId)) t.put((String) row.get("choice"), ((Number) row.get("cnt")).intValue());
		return t;
	}

	/** 배심원 다수결 - 표가 없으면 null, 1위가 동점이면 화해 권고 */
	static String majority(Map<String, Integer> tally) {
		int max = tally.values().stream().mapToInt(Integer::intValue).max().orElse(0);
		if (max == 0) return null;
		List<String> top = tally.entrySet().stream().filter(e -> e.getValue() == max).map(Map.Entry::getKey).toList();
		return top.size() == 1 ? top.get(0) : "SETTLE";
	}

	/** 선고 화면 (S08) */
	public Map<String, Object> view(long caseId) {
		TrialCase c = recordService.requireCase(caseId);
		List<Verdict> verdicts = verdictDao.findByCase(caseId);
		if (verdicts.isEmpty()) throw ApiException.notFound("판결문");
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("case", c);
		m.put("verdicts", verdicts.stream().map(VerdictService::verdictView).toList());
		m.put("appeal", appealDao.findByCase(caseId));
		return m;
	}

	public static Map<String, Object> verdictView(Verdict v) {
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("instance", v.getInstance());
		m.put("ruling", v.getRuling());
		m.put("orderText", v.getOrderText());
		m.put("reasons", JsonUtil.plain(v.getReason(), List.of()));
		m.put("penalty", v.getPenalty());
		m.put("citedPrecedents", JsonUtil.readStrings(v.getCitedPrecedents()));
		m.put("citedLaws", JsonUtil.plain(v.getCitedLaws(), List.of()));
		m.put("publicStats", JsonUtil.plain(v.getPublicStats(), List.of()));
		m.put("planner", JsonUtil.plain(v.getPlannerTrace(), null));
		m.put("jury", Map.of("P", v.getJuryP(), "D", v.getJuryD(), "SETTLE", v.getJurySettle(), "result", v.getJuryResult() == null ? "" : v.getJuryResult()));
		m.put("isMatched", v.getIsMatched());
		m.put("createdAt", v.getCreatedAt());
		return m;
	}

	/** 항소 (F17, 심화) - 패소한 쪽이 1회. 공개 사건은 투표를 다시 열어 배심원을 늘리고 비공개 사건은 바로 다시 판결합니다. 2심 판사 프롬프트에 1심 판결문을 더합니다. */
	@Transactional
	public void appeal(long caseId, AuthMember me, String reason) {
		TrialCase c = recordService.requireCase(caseId);
		String side = StatementService.requireSide(c, me);
		Verdict first = verdictDao.find(caseId, 1);
		if (!"SENTENCED".equals(c.getStatus()) || first == null) throw ApiException.conflict("선고된 사건만 항소할 수 있습니다.");
		if (appealDao.findByCase(caseId) != null) throw ApiException.conflict("항소는 한 번만 할 수 있습니다.");
		if ("SETTLE".equals(first.getRuling()) || side.equals(first.getRuling())) throw ApiException.forbidden("패소한 쪽만 항소할 수 있습니다.");
		appealDao.insert(caseId, me.memberId(), TextSafety.mask(reason.strip()));
		juryConsent.openDeliberation(caseId);
	}
}
