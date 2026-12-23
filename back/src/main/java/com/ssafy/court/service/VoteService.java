package com.ssafy.court.service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.Objects;

import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.algorithm.WilsonScore;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.VoteDao;
import com.ssafy.court.domain.JuryVote;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;

/** 배심원 투표 (F12) · 한 줄 의견 추천 (F21, Wilson score) · 사건 흥미로움 추천 */
@Service
@RequiredArgsConstructor
public class VoteService {

	private final CaseDao caseDao;
	private final VoteDao voteDao;
	private final TrialRecordService recordService;
	private final ApplicationEventPublisher events;

	/** 표가 들어옴 - 라이브 배심 화면이 투표 수를 갱신합니다 (LiveHub, 커밋 뒤). */
	public record VoteCast(long caseId) {
	}

	@Transactional
	public JuryVote vote(long caseId, AuthMember me, String choice, String opinion) {
		TrialCase c = recordService.requireReadableCase(caseDao.lockById(caseId), me);
		if (c.isParty(me.memberId())) throw ApiException.forbidden("사건 당사자는 배심원이 될 수 없습니다.");
		if (!"DELIBERATING".equals(c.getStatus()) || c.getVoteDeadline() == null || !c.getVoteDeadline().isAfter(LocalDateTime.now())) {
			throw ApiException.conflict("투표 기간이 아닙니다.");
		}
		if (!List.of("P", "D", "SETTLE").contains(choice)) throw ApiException.badRequest("원고 승, 피고 승, 화해 권고 중 하나를 고르세요.");
		if (voteDao.findMine(caseId, me.memberId()) != null) throw ApiException.conflict("이미 투표했습니다. 투표는 한 번만 할 수 있습니다.");
		JuryVote v = new JuryVote();
		v.setCaseId(caseId);
		v.setMemberId(me.memberId());
		v.setChoice(choice);
		v.setOpinion(TextSafety.scrub(TextSafety.mask(opinion.strip())));
		voteDao.insert(v);
		events.publishEvent(new VoteCast(caseId));
		return voteDao.findById(v.getVoteId());
	}

	/** 블라인드: 선고 전에는 다른 배심원의 선택을 가리고 한 줄 의견만 보여 줍니다. */
	public List<JuryVote> opinions(long caseId, AuthMember viewer) {
		return opinions(recordService.requireAccess(caseId, viewer), viewer);
	}

	public record JuryState(String status, LocalDateTime voteDeadline, int upCount, int downCount, List<JuryVote> opinions) {}

	public JuryState juryState(long caseId, AuthMember viewer) {
		TrialCase c = recordService.requireAccess(caseId, viewer);
		return new JuryState(c.getStatus(), c.getVoteDeadline(), c.getUpCount(), c.getDownCount(), opinions(c, viewer));
	}

	private List<JuryVote> opinions(TrialCase c, AuthMember viewer) {
		boolean reveal = "SENTENCED".equals(c.getStatus());
		List<JuryVote> votes = voteDao.findByCase(c.getCaseId());
		for (JuryVote v : votes) {
			boolean mine = viewer != null && Objects.equals(v.getMemberId(), viewer.memberId());
			if (!reveal && !mine) v.setChoice(null);
		}
		return votes;
	}

	/** 한 줄 의견 추천/비추천 - 추천이 생길 때마다 (up, n) 으로 Wilson score 갱신 O(1) */
	@Transactional
	public Map<String, Object> reactVote(long voteId, AuthMember me, Boolean up) {
		JuryVote v = voteDao.findById(voteId);
		if (v == null) throw ApiException.notFound("의견");
		recordService.requireReadableCase(v.getCaseId(), me);
		if (Objects.equals(v.getMemberId(), me.memberId())) throw ApiException.badRequest("자기 의견은 추천할 수 없습니다.");
		return applyReaction("VOTE", voteId, me.memberId(), up);
	}

	@Transactional
	public Map<String, Object> reactCase(long caseId, AuthMember me, Boolean up) {
		recordService.requireReadableCase(caseId, me);
		return applyReaction("CASE", caseId, me.memberId(), up);
	}

	private Map<String, Object> applyReaction(String type, long id, long memberId, Boolean up) {
		if (up == null) voteDao.unreact(type, id, memberId);
		else voteDao.react(type, id, memberId, up);
		Map<String, Object> counts = voteDao.reactionCounts(type, id);
		int ups = ((Number) counts.get("up")).intValue();
		int downs = ((Number) counts.get("down")).intValue();
		double score = WilsonScore.lowerBound(ups, ups + downs);
		if ("CASE".equals(type)) caseDao.updateReaction(id, ups, downs, score);
		else voteDao.updateReaction(id, ups, downs, score);
		return Map.of("up", ups, "down", downs, "wilsonScore", score, "mine", up == null ? "" : up);
	}
}
