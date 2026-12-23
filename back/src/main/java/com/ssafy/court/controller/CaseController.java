package com.ssafy.court.controller;

import java.util.List;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.Login;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.PageResult;
import com.ssafy.court.domain.Argument;
import com.ssafy.court.domain.JuryVote;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.StatementItem;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.CaseService;
import com.ssafy.court.service.ConsultService;
import com.ssafy.court.service.DebateService;
import com.ssafy.court.service.HuddleService;
import com.ssafy.court.service.JuryConsentService;
import com.ssafy.court.service.StatementService;
import com.ssafy.court.service.TrialRecordService;
import com.ssafy.court.service.VerdictService;
import com.ssafy.court.service.VoteService;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.RequiredArgsConstructor;

/** 사건 · 초대 · 상담 · 진술서 · 변론 · 투표 · 선고 (F04 ~ F17) */
@RestController
@RequiredArgsConstructor
public class CaseController {

	public record FileRequest(@NotBlank @Size(max = 40, message = "제목은 40자 이내입니다.") String title, @NotBlank String category,
			@NotBlank @Size(max = 200, message = "한 줄 요약은 200자 이내입니다.") String summary,
			@Size(max = 20, message = "관계는 20자 이내입니다.") String relation) {
	}

	public record MessageRequest(@NotBlank @Size(max = 1000, message = "메시지는 1000자 이내입니다.") String message) {
	}

	public record ItemsRequest(List<StatementItem> items) {
	}

	public record JuryRequest(boolean open) {
	}

	public record ConfirmRequest(boolean openToJury) {
	}

	public record InstructionRequest(@Size(max = 300, message = "변호사에게 전할 말은 300자 이내입니다.") String instruction) {
	}

	public record VoteRequest(@NotBlank String choice, @NotBlank @Size(max = 100, message = "한 줄 의견은 100자 이내입니다.") String opinion) {
	}

	public record ReactionRequest(Boolean up) {
	}

	public record AppealRequest(@NotBlank @Size(max = 300) String reason) {
	}

	private final CaseService caseService;
	private final ConsultService consultService;
	private final StatementService statementService;
	private final DebateService debateService;
	private final VoteService voteService;
	private final JuryConsentService juryConsent;
	private final VerdictService verdictService;
	private final TrialRecordService recordService;
	private final HuddleService huddleService;

	@GetMapping("/api/home")
	public Map<String, Object> home(@Login(required = false) AuthMember viewer) {
		return caseService.home(viewer);
	}

	@GetMapping("/api/meta/categories")
	public List<String> categories() {
		return CaseService.CATEGORIES;
	}

	@PostMapping("/api/cases")
	@ResponseStatus(HttpStatus.CREATED)
	public TrialCase file(@Login AuthMember me, @Valid @RequestBody FileRequest req) {
		return caseService.file(me, req.title(), req.category(), req.summary(), req.relation());
	}

	@GetMapping("/api/cases")
	public PageResult<TrialCase> list(@RequestParam(required = false) String status, @RequestParam(required = false) String category,
			@RequestParam(required = false) String type, @RequestParam(required = false) String q,
			@RequestParam(defaultValue = "latest") String sort, @RequestParam(defaultValue = "1") int page,
			@RequestParam(defaultValue = "12") int size) {
		return caseService.list(status, category, type, q, sort, page, size);
	}

	@GetMapping("/api/cases/{id}")
	public Map<String, Object> detail(@PathVariable long id, @Login(required = false) AuthMember viewer) {
		Map<String, Object> d = caseService.detail(id, viewer);
		if (d.get("mySide") instanceof String side) d.put("huddle", huddleService.status((TrialCase) d.get("case"), side));
		return d;
	}

	/** 사건 정보 수정 (F1303) - 원고만, 진술서 확정 전 */
	@PutMapping("/api/cases/{id}")
	public TrialCase update(@PathVariable long id, @Login AuthMember me, @Valid @RequestBody FileRequest req) {
		return caseService.update(id, me, req.title(), req.category(), req.summary(), req.relation());
	}


	@PostMapping("/api/cases/{id}/like")
	public Map<String, Object> likeCase(@PathVariable long id, @Login AuthMember me, @RequestBody ReactionRequest req) {
		return voteService.reactCase(id, me, req.up());
	}

	// ------------------------------------------------------------ 초대 (F05)
	@GetMapping("/api/invites/{code}")
	public Map<String, Object> invite(@PathVariable String code) {
		return caseService.invite(code);
	}

	@PostMapping("/api/invites/{code}/accept")
	public TrialCase accept(@PathVariable String code, @Login AuthMember me) {
		return caseService.accept(code, me);
	}

	// ------------------------------------------------------------ 상담 (F07) - SSE
	@PostMapping(value = "/api/cases/{id}/consult", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
	public SseEmitter consult(@PathVariable long id, @Login AuthMember me, @Valid @RequestBody MessageRequest req) {
		return consultService.send(id, me, req.message());
	}

	@GetMapping("/api/cases/{id}/consult")
	public Map<String, Object> consultHistory(@PathVariable long id, @Login AuthMember me) {
		return consultService.history(id, me);
	}

	// ------------------------------------------------------------ 진술서 (F08)
	@GetMapping("/api/cases/{id}/statement")
	public Map<String, Object> statement(@PathVariable long id, @Login AuthMember me) {
		return statementService.mine(id, me);
	}

	@PostMapping("/api/cases/{id}/statement")
	public Statement generateStatement(@PathVariable long id, @Login AuthMember me) {
		return statementService.generate(id, me);
	}

	@PutMapping("/api/cases/{id}/statement")
	public Statement updateStatement(@PathVariable long id, @Login AuthMember me, @RequestBody ItemsRequest req) {
		return statementService.update(id, me, req.items());
	}

	/** 상대가 오지 않았을 때 원고가 AI 국선변호인과 바로 재판을 시작합니다 (F10). */
	@PostMapping("/api/cases/{id}/defender")
	public Map<String, Object> startWithoutOpponent(@PathVariable long id, @Login AuthMember me) {
		return statementService.startWithoutOpponent(id, me);
	}

	/** 본문이 없으면 비공개로 봅니다 - 공개는 직접 고른 경우에만 동의로 칩니다. */
	@PostMapping("/api/cases/{id}/statement/confirm")
	public Map<String, Object> confirmStatement(@PathVariable long id, @Login AuthMember me, @RequestBody(required = false) ConfirmRequest req) {
		return statementService.confirm(id, me, req != null && req.openToJury());
	}

	// ------------------------------------------------------------ 변론 (F09, F11)
	@GetMapping("/api/cases/{id}/arguments")
	public List<Argument> arguments(@PathVariable long id, @Login(required = false) AuthMember viewer) {
		TrialCase c = recordService.requireReadableCase(id, viewer);
		return HuddleService.hideOthersPlans(recordService.arguments(id), viewer == null ? null : c.sideOf(viewer.memberId()));
	}

	/** 작전 회의 (F11) - 휴정 때 내 변호사의 제안 (판세, 작전 3가지, 묻고 싶은 것). 당사자만, 라운드마다 처음 열 때 만듭니다. */
	@PostMapping("/api/cases/{id}/huddle")
	public Map<String, Object> huddle(@PathVariable long id, @Login AuthMember me) {
		return huddleService.open(id, me);
	}

	/** 작전을 정해 변호사에게 전합니다 (비우면 변호사에게 맡김). 양측이 다 정하면 다음 라운드가 시작됩니다. */
	@PostMapping("/api/cases/{id}/arguments/instruction")
	public Map<String, Object> instruct(@PathVariable long id, @Login AuthMember me, @Valid @RequestBody InstructionRequest req) {
		return huddleService.finish(id, me, req.instruction());
	}

	/** 다음 라운드 - 휴정 중이면 "변호사에게 맡기기"와 같고, 변론이 멈춰 있으면 이어서 씁니다. */
	@PostMapping("/api/cases/{id}/arguments/next")
	public Map<String, Object> nextRound(@PathVariable long id, @Login AuthMember me) {
		TrialCase c = recordService.requireCase(id);
		if (!c.isParty(me.memberId()) && !me.isAdmin()) throw ApiException.forbidden("사건 당사자만 진행할 수 있습니다.");
		if (!"ARGUING".equals(c.getStatus())) throw ApiException.conflict("변론 공방 중인 사건이 아닙니다.");
		if (debateService.isRunning(id)) return Map.of("ok", true, "round", c.getCurrentRound(), "preparing", true);
		if (c.isParty(me.memberId()) && huddleService.isOpen(c)) return huddleService.finish(id, me, null);
		int round = Math.min(3, debateService.upcomingRound(c));
		debateService.advanceAsync(id);
		return Map.of("ok", true, "round", round);
	}

	// ------------------------------------------------------------ 투표 (F12, F21)
	/** 배심원 공개 동의를 바꿉니다 - 당사자만. 양쪽 모두 동의하면 변론 뒤 공개됩니다. */
	@PutMapping("/api/cases/{id}/jury")
	public Map<String, Object> changeJury(@PathVariable long id, @Login AuthMember me, @RequestBody JuryRequest req) {
		return juryConsent.change(id, me, req.open());
	}

	@PostMapping("/api/cases/{id}/votes/close")
	public Map<String, Object> closeVote(@PathVariable long id, @Login AuthMember me, @RequestParam(defaultValue = "false") boolean lastMinute) {
		return Map.of("voteDeadline", juryConsent.closeVote(id, me, lastMinute));
	}

	@PostMapping("/api/cases/{id}/votes")
	@ResponseStatus(HttpStatus.CREATED)
	public JuryVote vote(@PathVariable long id, @Login AuthMember me, @Valid @RequestBody VoteRequest req) {
		return voteService.vote(id, me, req.choice(), req.opinion());
	}

	@GetMapping("/api/cases/{id}/jury-state")
	public VoteService.JuryState juryState(@PathVariable long id, @Login(required = false) AuthMember viewer) {
		return voteService.juryState(id, viewer);
	}

	@GetMapping("/api/cases/{id}/votes")
	public List<JuryVote> votes(@PathVariable long id, @Login(required = false) AuthMember viewer) {
		return voteService.opinions(id, viewer);
	}

	@PostMapping("/api/votes/{voteId}/like")
	public Map<String, Object> likeVote(@PathVariable long voteId, @Login AuthMember me, @RequestBody ReactionRequest req) {
		return voteService.reactVote(voteId, me, req.up());
	}

	// ------------------------------------------------------------ 선고 (F14), 항소 (F17)
	@GetMapping("/api/cases/{id}/verdict")
	public Map<String, Object> verdict(@PathVariable long id, @Login(required = false) AuthMember viewer) {
		return verdictService.view(recordService.requireReadableCase(id, viewer));
	}

	@PostMapping("/api/cases/{id}/appeal")
	public Map<String, Object> appeal(@PathVariable long id, @Login AuthMember me, @Valid @RequestBody AppealRequest req) {
		verdictService.appeal(id, me, req.reason());
		return Map.of("ok", true);
	}
}
