package com.ssafy.court.service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.algorithm.EloRating;
import com.ssafy.court.algorithm.WilsonScore;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.MemberDao;
import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.dao.VoteDao;
import com.ssafy.court.domain.JuryVote;
import com.ssafy.court.domain.Member;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.domain.Verdict;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 랭킹 (F21) · AI vs 민심 통계 (F22) 조회와, 랭킹 정산 Job 이 부르는 정산 로직.
 * - Elo: 선고됐지만 아직 정산되지 않은 사건마다 투표한 배심원 m명의 점수를 갱신 (사건당 O(m))
 * - Wilson: 추천 수로 전체 재계산 (실시간 갱신에서 누락된 것 보정)
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class RankingService {

	/** 랭킹에 오르는 최소 투표 수 (MemberDao.RANKED 와 같게) */
	public static final int MIN_VOTES = 3;

	private final CaseDao caseDao;
	private final MemberDao memberDao;
	private final VoteDao voteDao;
	private final VerdictDao verdictDao;

	public List<TrialCase> popularCases(int limit) {
		return caseDao.search(null, null, "PUBLIC", null, null, "popular", limit, 0);
	}

	public List<Map<String, Object>> topJurors(int limit) {
		return memberDao.topJurors(limit);
	}

	/** 내 배심원 순위 - 투표 3회 미만이면 순위 없이 남은 횟수만 */
	public Map<String, Object> standing(long memberId) {
		Map<String, Object> stats = memberDao.jurorStats(memberId);
		if (stats == null) throw ApiException.notFound("회원");
		Map<String, Object> m = new LinkedHashMap<>(stats);
		boolean ranked = ranked(stats, 0);
		m.put("rank", ranked ? memberDao.rankAt(memberId, num(stats.get("elo"))) : null);
		m.put("jurors", memberDao.countRanked());
		m.put("minVotes", MIN_VOTES);
		// 손님(가입 없이 참여한 배심원)은 랭킹에서 빠집니다 - 화면이 "몇 번 더 하면 등재"라고 잘못 안내하지 않게 알려 줍니다.
		m.put("guest", "GUEST".equals(m.remove("accountType")));
		return m;
	}

	/**
	 * 이 사건에서 내 표가 어떻게 됐는지 - 다수 의견과 같았는지, 점수와 순위가 얼마나 움직였는지.
	 * 순위는 다른 배심원의 지금 점수에 이 사건 전 · 후 내 점수를 넣어 잽니다 (이 사건 하나의 효과만 보이게).
	 */
	public Map<String, Object> myJury(long caseId, long memberId) {
		JuryVote vote = voteDao.findMine(caseId, memberId);
		if (vote == null) return Map.of("voted", false);
		Map<String, Object> stats = memberDao.jurorStats(memberId);
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("voted", true);
		m.put("choice", vote.getChoice());
		m.put("elo", num(stats.get("elo")));
		m.put("votes", num(stats.get("votes")));
		m.put("minVotes", MIN_VOTES);
		Verdict v = verdictDao.find(caseId, 1);
		if (v != null && v.getJuryResult() != null) {
			int decided = v.getJuryP() + v.getJuryD();
			double p = decided == 0 ? 0.5 : v.getJuryP() / (double) decided;
			m.put("juryResult", v.getJuryResult());
			m.put("matched", vote.getChoice().equals(v.getJuryResult()));
			m.put("difficulty", (int) Math.round(EloRating.difficulty(p)));
			m.put("aiRuling", v.getRuling());
		}
		Map<String, Object> change = memberDao.eloChange(memberId, caseId);
		m.put("settled", change != null);
		if (change != null) {
			int before = num(change.get("beforeElo")), after = num(change.get("afterElo"));
			m.put("beforeElo", before);
			m.put("afterElo", after);
			m.put("delta", after - before);
			// 이 사건 전에도 랭킹에 있었는지 (투표 수 - 1 로 판단)
			m.put("rankBefore", ranked(stats, 1) ? memberDao.rankAt(memberId, before) : null);
			m.put("rankAfter", ranked(stats, 0) ? memberDao.rankAt(memberId, after) : null);
			m.put("jurors", memberDao.countRanked());
		}
		return m;
	}

	private static boolean ranked(Map<String, Object> stats, int fewer) {
		return !"GUEST".equals(stats.get("accountType")) && num(stats.get("votes")) - fewer >= MIN_VOTES;
	}

	private static int num(Object o) {
		return o == null ? 0 : ((Number) o).intValue();
	}

	public Map<String, Object> matchRate() {
		List<Map<String, Object>> rows = verdictDao.matchStats();
		long total = rows.stream().mapToLong(r -> ((Number) r.get("total")).longValue()).sum();
		long matched = rows.stream().mapToLong(r -> ((Number) r.get("matched")).longValue()).sum();
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("overall", Map.of("total", total, "matched", matched, "rate", total == 0 ? 0 : matched / (double) total));
		m.put("byCategory", rows);
		return m;
	}

	// ------------------------------------------------------------------ 랭킹 정산 Job

	/** 배심원 Elo 정산 - 반환: 갱신한 배심원 수 */
	@Transactional
	public int settleElo(TrialCase c) {
		// 선고 직후 · 라이브 배심 · 랭킹 정산 Job 이 같은 사건을 두 번 정산하지 않게
		Integer done = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM elo_history WHERE case_id = ?", Integer.class, c.getCaseId());
		if (done != null && done > 0) return 0;
		Verdict v = verdictDao.find(c.getCaseId(), 1);
		if (v == null || v.getJuryResult() == null) return 0;
		List<JuryVote> votes = voteDao.findByCase(c.getCaseId());
		long pVotes = votes.stream().filter(x -> "P".equals(x.getChoice())).count();
		long dVotes = votes.stream().filter(x -> "D".equals(x.getChoice())).count();
		double p = pVotes + dVotes == 0 ? 0.5 : pVotes / (double) (pVotes + dVotes);
		double difficulty = EloRating.difficulty(p);
		int updated = 0;
		for (JuryVote vote : votes) {
			Member m = memberDao.findById(vote.getMemberId());
			if (m == null) continue;
			int after = EloRating.update(m.getElo(), difficulty, vote.getChoice().equals(v.getJuryResult()));
			memberDao.updateElo(m.getMemberId(), after);
			insertHistory(m.getMemberId(), c.getCaseId(), m.getElo(), after);
			updated++;
		}
		return updated;
	}

	private final org.springframework.jdbc.core.JdbcTemplate jdbcTemplate;

	private void insertHistory(long memberId, long caseId, int before, int after) {
		jdbcTemplate.update("INSERT IGNORE INTO elo_history (member_id, case_id, before_elo, after_elo) VALUES (?, ?, ?, ?)", memberId, caseId, before, after);
	}

	/** 사건 · 한 줄 의견 Wilson score 전체 재계산 - 반환: 갱신 건수 */
	@Transactional
	public int recomputeWilson() {
		int n = 0;
		for (TrialCase c : caseDao.findAllReactionCounts()) {
			caseDao.updateReaction(c.getCaseId(), c.getUpCount(), c.getDownCount(), WilsonScore.lowerBound(c.getUpCount(), c.getUpCount() + c.getDownCount()));
			n++;
		}
		for (JuryVote v : voteDao.findAllReactionCounts()) {
			voteDao.updateReaction(v.getVoteId(), v.getLikeCount(), v.getDislikeCount(), WilsonScore.lowerBound(v.getLikeCount(), v.getLikeCount() + v.getDislikeCount()));
			n++;
		}
		return n;
	}

	/** 카테고리별 AI vs 민심 일치율 - 반환: 카테고리 수 */
	@Transactional
	public int refreshMatchStats() {
		List<Map<String, Object>> rows = verdictDao.matchByCategory();
		for (Map<String, Object> r : rows) {
			long total = ((Number) r.get("total")).longValue();
			long matched = ((Number) r.get("matched")).longValue();
			verdictDao.upsertMatchStats((String) r.get("category"), total, matched, total == 0 ? 0 : matched / (double) total);
		}
		return rows.size();
	}
}
