package com.ssafy.court.service;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class CaseLifecycleService {
	private final CaseDao caseDao;
	private final TrialRecordService records;

	public Map<String, Object> state(long id, AuthMember me) {
		return view(records.requireReadableCase(id, me), me);
	}

	@Transactional
	public Map<String, Object> finishConsultation(long id, AuthMember me) {
		TrialCase c = lockedParty(id, me);
		if (!c.isConsultationOnly()) throw ApiException.conflict("상담 전용 기록에서만 사용할 수 있습니다.");
		if ("CLOSED".equals(c.getStatus())) return view(c, me);
		requireOpen(c);
		if (caseDao.finishConsultation(id) == 0) throw ApiException.conflict("상담 상태가 변경되었습니다.");
		return view(caseDao.findById(id), me);
	}

	@Transactional
	public void delete(long id, AuthMember me) {
		TrialCase c = lockedParty(id, me);
		if (!Objects.equals(me.memberId(), c.getPlaintiffId())) throw ApiException.forbidden("재판을 연 당사자만 삭제할 수 있습니다.");
		requireOpen(c);
		if (c.getDefendantId() != null) throw ApiException.conflict("상대방이 참여한 재판은 종료를 요청해주세요.");
		if (caseDao.deleteUnjoined(id, me.memberId()) == 0) throw ApiException.conflict("참여 상태가 변경되었습니다. 다시 확인해주세요.");
	}

	@Transactional
	public Map<String, Object> request(long id, AuthMember me) {
		TrialCase c = lockedParty(id, me);
		requireOpen(c);
		if (c.getDefendantId() == null) throw ApiException.conflict("상대방이 참여하기 전에는 재판 삭제를 이용해주세요.");
		if (c.getClosureRequestId() != null) {
			if (Objects.equals(me.memberId(), c.getClosureRequestedBy())) return view(c, me);
			throw ApiException.conflict("상대방의 종료 요청에 먼저 응답해주세요.");
		}
		caseDao.requestClosure(id, UUID.randomUUID().toString(), me.memberId());
		return view(caseDao.findById(id), me);
	}

	@Transactional
	public Map<String, Object> respond(long id, String requestId, boolean accept, AuthMember me) {
		TrialCase c = lockedParty(id, me);
		requireOpen(c);
		requireRequest(c, requestId);
		if (Objects.equals(me.memberId(), c.getClosureRequestedBy())) throw ApiException.forbidden("본인의 종료 요청에는 동의할 수 없습니다.");
		if (accept) caseDao.closeByAgreement(id, requestId);
		else caseDao.clearClosure(id, requestId);
		return view(caseDao.findById(id), me);
	}

	@Transactional
	public Map<String, Object> cancel(long id, String requestId, AuthMember me) {
		TrialCase c = lockedParty(id, me);
		requireOpen(c);
		requireRequest(c, requestId);
		if (!Objects.equals(me.memberId(), c.getClosureRequestedBy())) throw ApiException.forbidden("요청한 당사자만 취소할 수 있습니다.");
		caseDao.clearClosure(id, requestId);
		return view(caseDao.findById(id), me);
	}

	private TrialCase lockedParty(long id, AuthMember me) {
		TrialCase c = caseDao.lockById(id);
		if (c == null) throw ApiException.notFound("재판");
		if (!c.isParty(me.memberId())) throw ApiException.forbidden("재판 당사자만 관리할 수 있습니다.");
		return c;
	}

	private void requireOpen(TrialCase c) {
		if (c.isFinished()) throw ApiException.conflict("이미 종료되거나 선고된 재판입니다.");
	}

	private void requireRequest(TrialCase c, String requestId) {
		if (requestId == null || !requestId.equals(c.getClosureRequestId())) throw ApiException.conflict("종료 요청이 변경되었습니다. 다시 확인해주세요.");
	}

	private Map<String, Object> view(TrialCase c, AuthMember me) {
		if (!c.isParty(me.memberId())) return Map.of("available", false);
		boolean pending = c.getClosureRequestId() != null && !c.isFinished();
		boolean own = pending && Objects.equals(me.memberId(), c.getClosureRequestedBy());
		Map<String, Object> result = new LinkedHashMap<>();
		result.put("available", true);
		result.put("status", c.getStatus());
		result.put("consultationOnly", c.isConsultationOnly());
		result.put("canFinishConsultation", c.isConsultationOnly() && !c.isFinished());
		result.put("closedAt", c.getClosedAt());
		result.put("opponentJoined", c.getDefendantId() != null);
		result.put("canDelete", !c.isFinished() && c.getDefendantId() == null && Objects.equals(me.memberId(), c.getPlaintiffId()));
		result.put("canRequestClose", !c.isFinished() && c.getDefendantId() != null && !pending);
		result.put("requestId", pending ? c.getClosureRequestId() : null);
		result.put("requestedAt", pending ? c.getClosureRequestedAt() : null);
		result.put("requestedByMe", own);
		result.put("canRespond", pending && !own);
		return result;
	}
}
