package com.ssafy.court.service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.algorithm.EloRating;
import com.ssafy.court.algorithm.WilsonScore;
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

	private final CaseDao caseDao;
	private final MemberDao memberDao;
	private final VoteDao voteDao;
	private final VerdictDao verdictDao;

	public List<TrialCase> popularCases(int limit) {
		return caseDao.search(null, null, "PUBLIC", null, null, "popular", limit, 0);
	}

	public List<Member> topJurors(int limit) {
		return memberDao.topJurors(limit);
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
