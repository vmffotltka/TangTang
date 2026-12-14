package com.ssafy.court.service;

import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;

/**
 * 배심원 공개 동의 (F12) - 당사자 사건은 원고와 피고가 모두 동의해야 변론이 끝난 뒤 공개되고 배심원 투표가 열립니다.
 * 한쪽이라도 동의하지 않으면 비공개로 두고, 올 수 없는 배심원을 기다리지 않고 바로 판결합니다.
 * 공개한 뒤에도 당사자 한쪽이 언제든 비공개로 되돌릴 수 있습니다.
 */
@Service
@RequiredArgsConstructor
public class JuryConsentService {

	/** 배심원을 기다리지 않고 바로 판결할 사건 - 커밋된 뒤 VerdictService 가 받습니다. */
	public record JudgeNow(long caseId) {
	}

	private static final List<String> BEFORE_JURY = List.of("FILED", "CONSULTING", "ARGUING");

	private final CaseDao caseDao;
	private final StatementDao statementDao;
	private final ApplicationEventPublisher events;

	@Value("${court.trial.vote-hours:24}")
	private int voteHours = 24;

	/** 변론이 끝났거나 항소가 접수됐을 때 - 배심원을 부르거나 바로 판결로 넘깁니다. */
	@Transactional
	public void openDeliberation(long caseId) {
		TrialCase c = caseDao.lockById(caseId);
		if (c == null || !List.of("ARGUING", "SENTENCED").contains(c.getStatus())) return;
		boolean jury = c.isPublicCase() || (agreed(caseId, "P") && agreed(caseId, "D") && caseDao.publish(caseId) > 0);
		LocalDateTime now = LocalDateTime.now();
		caseDao.startDeliberation(caseId, jury ? now.plusHours(voteHours) : now);
		if (!jury) events.publishEvent(new JudgeNow(caseId));
	}

	/** 내 동의를 바꿉니다. 이미 공개된 재판에서 거두면 바로 비공개가 되고, 투표 중이었다면 그때까지의 표로 판결합니다. */
	@Transactional
	public Map<String, Object> change(long caseId, AuthMember me, boolean open) {
		TrialCase c = caseDao.lockById(caseId);
		if (c == null) throw ApiException.notFound("사건");
		String side = StatementService.requireSide(c, me);
		if (c.isPublicCase()) {
			if (!open) {
				caseDao.unpublish(caseId);
				statementDao.updateOpenToJury(caseId, side, false);
				if ("DELIBERATING".equals(c.getStatus())) {
					caseDao.updateVoteDeadline(caseId, LocalDateTime.now());
					events.publishEvent(new JudgeNow(caseId));
				}
			}
		} else {
			if (!BEFORE_JURY.contains(c.getStatus())) throw ApiException.conflict("변론이 끝난 재판은 배심원을 부를 수 없습니다.");
			Statement mine = statementDao.find(caseId, side);
			if (mine == null || !mine.isConfirmed()) throw ApiException.conflict("진술서를 제출할 때 고를 수 있습니다.");
			statementDao.updateOpenToJury(caseId, side, open);
		}
		return view(caseDao.findById(caseId), side, statementDao.findByCase(caseId));
	}

	private boolean agreed(long caseId, String side) {
		Statement s = statementDao.find(caseId, side);
		return s != null && s.isConfirmed() && s.isOpenToJury();
	}

	/** 당사자에게 보여 줄 공개 상태 - 상대의 선택은 상대가 동의했을 때만 알려 줍니다. */
	static Map<String, Object> view(TrialCase c, String side, List<Statement> statements) {
		boolean mine = false, confirmed = false, opponent = false;
		for (Statement s : statements) {
			if (s.getSide().equals(side)) {
				mine = s.isOpenToJury();
				confirmed = s.isConfirmed();
			} else {
				opponent = s.isConfirmed() && s.isOpenToJury();
			}
		}
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("published", c.isPublicCase());
		m.put("mine", mine);
		m.put("opponentAgreed", opponent);
		m.put("canChange", c.isPublicCase() || (confirmed && BEFORE_JURY.contains(c.getStatus())));
		return m;
	}
}
