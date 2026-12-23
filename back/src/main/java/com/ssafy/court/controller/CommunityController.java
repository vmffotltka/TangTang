package com.ssafy.court.controller;

import java.util.List;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.Login;
import com.ssafy.court.common.PageResult;
import com.ssafy.court.domain.Comment;
import com.ssafy.court.domain.Post;
import com.ssafy.court.domain.Qna;
import com.ssafy.court.domain.Report;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.CommentStream;
import com.ssafy.court.service.CommunityService;
import com.ssafy.court.service.PrecedentService;
import com.ssafy.court.service.RankingService;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.RequiredArgsConstructor;

/** 공지 (F19) · 게시판 · 댓글 (F20) · QnA (F28) · 신고 (F26) · 판례 검색 (F15) · 랭킹 (F21, F22) */
@RestController
@RequiredArgsConstructor
public class CommunityController {

	public record PostRequest(@NotBlank @Size(max = 100, message = "제목은 100자 이내입니다.") String title,
			@NotBlank @Size(max = 5000, message = "내용은 5000자 이내입니다.") String content, Boolean pinned) {
	}

	public record CommentUpdateRequest(@NotBlank @Size(max = 500) String content) {
	}

	public record CommentRequest(@NotBlank String targetType, long targetId, @NotBlank @Size(max = 500) String content) {
	}

	public record AnswerRequest(@NotBlank String answer) {
	}

	public record ReportRequest(@NotBlank String targetType, long targetId, @NotBlank @Size(max = 200) String reason) {
	}

	private final CommunityService community;
	private final CommentStream commentStream;
	private final PrecedentService precedentService;
	private final RankingService rankingService;

	// ------------------------------------------------------------ 공지사항 (작성은 관리자)
	@GetMapping("/api/notices")
	public PageResult<Post> notices(@RequestParam(defaultValue = "1") int page, @RequestParam(defaultValue = "10") int size) {
		return community.notices(page, size);
	}

	@GetMapping("/api/notices/{id}")
	public Post notice(@PathVariable long id) {
		return community.notice(id);
	}

	@PostMapping("/api/notices")
	@ResponseStatus(HttpStatus.CREATED)
	public Post writeNotice(@Login(admin = true) AuthMember admin, @Valid @RequestBody PostRequest req) {
		return community.writeNotice(admin, req.title(), req.content(), Boolean.TRUE.equals(req.pinned()));
	}

	@PutMapping("/api/notices/{id}")
	public Post updateNotice(@PathVariable long id, @Login(admin = true) AuthMember admin, @Valid @RequestBody PostRequest req) {
		return community.updateNotice(id, req.title(), req.content(), Boolean.TRUE.equals(req.pinned()));
	}

	@DeleteMapping("/api/notices/{id}")
	public Map<String, Object> deleteNotice(@PathVariable long id, @Login(admin = true) AuthMember admin) {
		community.deleteNotice(id);
		return Map.of("ok", true);
	}

	// ------------------------------------------------------------ 자유게시판
	@GetMapping("/api/boards")
	public PageResult<Post> boards(@RequestParam(required = false) String q, @RequestParam(defaultValue = "1") int page,
			@RequestParam(defaultValue = "10") int size) {
		return community.boards(q, page, size);
	}

	@GetMapping("/api/boards/{id}")
	public Post board(@PathVariable long id, @Login(required = false) AuthMember viewer) {
		return community.board(id, viewer);
	}

	@PostMapping("/api/boards")
	@ResponseStatus(HttpStatus.CREATED)
	public Post writeBoard(@Login AuthMember me, @Valid @RequestBody PostRequest req) {
		return community.writeBoard(me, req.title(), req.content());
	}

	@PutMapping("/api/boards/{id}")
	public Post updateBoard(@PathVariable long id, @Login AuthMember me, @Valid @RequestBody PostRequest req) {
		return community.updateBoard(id, me, req.title(), req.content());
	}

	@DeleteMapping("/api/boards/{id}")
	public Map<String, Object> deleteBoard(@PathVariable long id, @Login AuthMember me) {
		community.deleteBoard(id, me);
		return Map.of("ok", true);
	}

	// ------------------------------------------------------------ 댓글
	@GetMapping(value = "/api/cases/{id}/comments/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
	public SseEmitter commentStream(@PathVariable long id) {
		return commentStream.subscribe(id);
	}

	@GetMapping("/api/comments")
	public List<Comment> comments(@RequestParam String targetType, @RequestParam long targetId, @Login(required = false) AuthMember viewer) {
		return community.comments(targetType, targetId, viewer);
	}

	@PostMapping("/api/comments")
	@ResponseStatus(HttpStatus.CREATED)
	public Comment writeComment(@Login AuthMember me, @Valid @RequestBody CommentRequest req) {
		return community.writeComment(me, req.targetType(), req.targetId(), req.content());
	}

	@PutMapping("/api/comments/{id}")
	public Comment updateComment(@PathVariable long id, @Login AuthMember me, @Valid @RequestBody CommentUpdateRequest req) {
		return community.updateComment(id, me, req.content());
	}

	@DeleteMapping("/api/comments/{id}")
	public Map<String, Object> deleteComment(@PathVariable long id, @Login AuthMember me) {
		community.deleteComment(id, me);
		return Map.of("ok", true);
	}

	// ------------------------------------------------------------ QnA
	@GetMapping("/api/qna")
	public PageResult<Qna> qnas(@RequestParam(required = false) String status, @RequestParam(defaultValue = "1") int page,
			@RequestParam(defaultValue = "10") int size) {
		return community.qnas(status, page, size);
	}

	@GetMapping("/api/qna/{id}")
	public Qna qna(@PathVariable long id) {
		return community.qna(id);
	}

	@PostMapping("/api/qna")
	@ResponseStatus(HttpStatus.CREATED)
	public Qna ask(@Login AuthMember me, @Valid @RequestBody PostRequest req) {
		return community.ask(me, req.title(), req.content());
	}

	@PutMapping("/api/qna/{id}")
	public Qna updateQna(@PathVariable long id, @Login AuthMember me, @Valid @RequestBody PostRequest req) {
		return community.updateQna(id, me, req.title(), req.content());
	}

	@DeleteMapping("/api/qna/{id}")
	public Map<String, Object> deleteQna(@PathVariable long id, @Login AuthMember me) {
		community.deleteQna(id, me);
		return Map.of("ok", true);
	}

	@PostMapping("/api/admin/qna/{id}/answer")
	public Qna answer(@PathVariable long id, @Login(admin = true) AuthMember admin, @Valid @RequestBody AnswerRequest req) {
		return community.answer(id, admin, req.answer());
	}

	// ------------------------------------------------------------ 신고
	@PostMapping("/api/reports")
	@ResponseStatus(HttpStatus.CREATED)
	public Report report(@Login AuthMember me, @Valid @RequestBody ReportRequest req) {
		return community.report(me, req.targetType(), req.targetId(), req.reason());
	}

	// ------------------------------------------------------------ 판례 검색 · 랭킹 · 통계
	@GetMapping("/api/precedents")
	public List<Map<String, Object>> precedents(@RequestParam String q, @RequestParam(required = false) String category,
			@RequestParam(defaultValue = "5") int k) {
		return precedentService.search(q, category, Math.min(k, 20), null);
	}

	@GetMapping("/api/rankings/cases")
	public List<TrialCase> rankingCases(@RequestParam(defaultValue = "10") int limit) {
		return rankingService.popularCases(Math.min(limit, 50));
	}

	@GetMapping("/api/rankings/jurors")
	public List<Map<String, Object>> rankingJurors(@RequestParam(defaultValue = "10") int limit) {
		return rankingService.topJurors(Math.min(limit, 50));
	}

	/** 내 배심원 순위 · 전적 */
	@GetMapping("/api/rankings/me")
	public Map<String, Object> myRanking(@Login AuthMember me) {
		return rankingService.standing(me.memberId());
	}

	/** 이 사건에서 내 표의 결과 - 다수 의견 적중 여부, 점수 · 순위 변동 */
	@GetMapping("/api/cases/{id}/my-jury")
	public Map<String, Object> myJury(@PathVariable long id, @Login AuthMember me) {
		return rankingService.myJury(id, me.memberId());
	}

	@GetMapping("/api/stats/match-rate")
	public Map<String, Object> matchRate() {
		return rankingService.matchRate();
	}
}
