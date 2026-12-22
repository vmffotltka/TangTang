package com.ssafy.court.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.HashMap;
import java.util.Map;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.MemberDao;
import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.dao.VoteDao;
import com.ssafy.court.domain.JuryVote;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.domain.Verdict;

/** 배심원 성적표 - 선고 즉시 정산이 두 번 일어나지 않는지, 내 표의 결과(점수 · 순위 변동)가 맞게 나오는지 */
class JuryStandingTest {

	private final MemberDao members = mock(MemberDao.class);
	private final VoteDao votes = mock(VoteDao.class);
	private final VerdictDao verdicts = mock(VerdictDao.class);
	private final JdbcTemplate jdbc = mock(JdbcTemplate.class);
	private RankingService ranking;

	@BeforeEach
	void setUp() {
		ranking = new RankingService(mock(CaseDao.class), members, votes, verdicts, jdbc);
	}

	private static Map<String, Object> stats(int elo, int votes) {
		Map<String, Object> m = new HashMap<>();
		m.put("memberId", 7L);
		m.put("nickname", "배심원");
		m.put("elo", elo);
		m.put("votes", (long) votes);
		m.put("accountType", "EMAIL");
		return m;
	}

	@Test
	void anAlreadySettledCaseIsNotSettledAgain() {
		TrialCase c = new TrialCase();
		c.setCaseId(5L);
		when(jdbc.queryForObject(org.mockito.ArgumentMatchers.anyString(), eq(Integer.class), eq(5L))).thenReturn(12);

		assertThat(ranking.settleElo(c)).isZero();
		verify(members, never()).updateElo(anyLong(), anyInt());
	}

	@Test
	void myJuryShowsTheScoreAndRankChangeOfThisCase() {
		JuryVote vote = new JuryVote();
		vote.setChoice("P");
		Verdict v = new Verdict();
		v.setRuling("P");
		v.setJuryResult("P");
		v.setJuryP(6);
		v.setJuryD(4);
		when(votes.findMine(5L, 7L)).thenReturn(vote);
		when(verdicts.find(5L, 1)).thenReturn(v);
		when(members.jurorStats(7L)).thenReturn(stats(1593, 5));
		when(members.eloChange(7L, 5L)).thenReturn(Map.of("beforeElo", 1574, "afterElo", 1593));
		when(members.rankAt(7L, 1574)).thenReturn(9);
		when(members.rankAt(7L, 1593)).thenReturn(4);
		when(members.countRanked()).thenReturn(30);

		Map<String, Object> r = ranking.myJury(5L, 7L);

		assertThat(r).containsEntry("matched", true).containsEntry("delta", 19)
				.containsEntry("rankBefore", 9).containsEntry("rankAfter", 4).containsEntry("aiRuling", "P");
		// 6:4 로 갈린 사건 - 난이도는 1500 과 1900 사이
		assertThat((int) r.get("difficulty")).isBetween(1500, 1900);
	}

	@Test
	void aJurorWhoJustReachedThreeVotesIsNewlyRanked() {
		JuryVote vote = new JuryVote();
		vote.setChoice("D");
		Verdict v = new Verdict();
		v.setRuling("P");
		v.setJuryResult("P");
		when(votes.findMine(5L, 7L)).thenReturn(vote);
		when(verdicts.find(5L, 1)).thenReturn(v);
		when(members.jurorStats(7L)).thenReturn(stats(1488, 3));
		when(members.eloChange(7L, 5L)).thenReturn(Map.of("beforeElo", 1500, "afterElo", 1488));
		when(members.rankAt(7L, 1488)).thenReturn(28);

		Map<String, Object> r = ranking.myJury(5L, 7L);

		assertThat(r).containsEntry("matched", false).containsEntry("delta", -12).containsEntry("rankAfter", 28);
		assertThat(r.get("rankBefore")).isNull();
	}

	@Test
	void someoneWhoDidNotVoteGetsNoReport() {
		assertThat(ranking.myJury(5L, 7L)).containsEntry("voted", false);
	}
}
