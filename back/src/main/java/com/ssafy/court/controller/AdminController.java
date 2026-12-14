package com.ssafy.court.controller;

import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.Login;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.LogDao;
import com.ssafy.court.dao.MemberDao;
import com.ssafy.court.domain.Report;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.CommunityService;
import com.ssafy.court.service.MemberService;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import lombok.RequiredArgsConstructor;

/** 관리자 (S14) - 대시보드 (F27), 신고 처리 (F26), 시연용 투표 즉시 마감 */
@RestController
@RequiredArgsConstructor
public class AdminController {

	public record HandleRequest(String status) {
	}

	public record CloseVoteRequest(Integer minutes) {
	}

	public record TemporaryPasswordRequest(@NotBlank String email) {
	}

	private final CaseDao caseDao;
	private final MemberDao memberDao;
	private final LogDao logDao;
	private final AiGateway ai;
	private final CommunityService community;
	private final MemberService members;

	@GetMapping("/api/admin/dashboard")
	public Map<String, Object> dashboard(@Login(admin = true) AuthMember admin) {
		List<Map<String, Object>> llm = logDao.llmStats();
		long calls = llm.stream().mapToLong(r -> ((Number) r.get("calls")).longValue()).sum();
		long failures = llm.stream().mapToLong(r -> ((Number) r.get("failures")).longValue()).sum();
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("aiConnected", ai.isAvailable());
		m.put("members", memberDao.countAll());
		m.put("casesByStatus", caseDao.countByStatus());
		m.put("llm", Map.of("calls", calls, "failures", failures, "failureRate", calls == 0 ? 0 : failures / (double) calls, "byAgent", llm));
		m.put("batchLogs", logDao.recentBatchLogs(30));
		return m;
	}

	@GetMapping("/api/admin/reports")
	public List<Report> reports(@Login(admin = true) AuthMember admin) {
		return community.reports();
	}

	@PutMapping("/api/admin/reports/{id}")
	public Map<String, Object> handle(@PathVariable long id, @Login(admin = true) AuthMember admin, @RequestBody HandleRequest req) {
		community.handleReport(id, req.status());
		return Map.of("ok", true);
	}

	/** 비밀번호를 잊은 회원 - 본인을 확인한 관리자가 임시 비밀번호를 발급해 전달합니다. */
	@PostMapping("/api/admin/members/temporary-password")
	public Map<String, Object> temporaryPassword(@Login(admin = true) AuthMember admin, @Valid @RequestBody TemporaryPasswordRequest req) {
		return Map.of("temporaryPassword", members.issueTemporaryPassword(req.email()));
	}

	/** 시연 때 투표 마감을 기다릴 수 없으므로 즉시(또는 n분 뒤) 마감 - 다음 판결 확정 Job 이 선고합니다. */
	@PostMapping("/api/admin/cases/{id}/close-vote")
	public Map<String, Object> closeVote(@PathVariable long id, @Login(admin = true) AuthMember admin, @RequestBody(required = false) CloseVoteRequest req) {
		TrialCase c = caseDao.findById(id);
		if (c == null) throw ApiException.notFound("사건");
		if (!"DELIBERATING".equals(c.getStatus())) throw ApiException.conflict("배심원 심리 중인 사건이 아닙니다.");
		int minutes = req == null || req.minutes() == null ? 0 : Math.max(0, req.minutes());
		LocalDateTime deadline = minutes == 0 ? LocalDateTime.now().minusSeconds(1) : LocalDateTime.now().plusMinutes(minutes);
		caseDao.updateVoteDeadline(id, deadline);
		return Map.of("ok", true, "voteDeadline", deadline);
	}
}
