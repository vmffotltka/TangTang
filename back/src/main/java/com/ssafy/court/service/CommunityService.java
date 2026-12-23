package com.ssafy.court.service;

import java.util.List;
import java.util.Objects;

import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.PageResult;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.BoardDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.CommentDao;
import com.ssafy.court.dao.NoticeDao;
import com.ssafy.court.dao.QnaDao;
import com.ssafy.court.dao.ReportDao;
import com.ssafy.court.domain.Comment;
import com.ssafy.court.domain.Post;
import com.ssafy.court.domain.Qna;
import com.ssafy.court.domain.Report;

import lombok.RequiredArgsConstructor;

/** 공지사항 (F19), 자유게시판 · 방청석 댓글 (F20), QnA (F28), 신고와 모더레이션 (F26) */
@Service
@RequiredArgsConstructor
public class CommunityService {

	private final NoticeDao noticeDao;
	private final BoardDao boardDao;
	private final CommentDao commentDao;
	private final QnaDao qnaDao;
	private final ReportDao reportDao;
	private final CaseDao caseDao;
	private final TrialRecordService recordService;
	private final ApplicationEventPublisher events;

	// ------------------------------------------------------------ 공지사항
	public PageResult<Post> notices(int page, int size) {
		return new PageResult<>(noticeDao.findPage(size, PageResult.offset(page, size)), page, size, noticeDao.count());
	}

	public Post notice(long id) {
		Post p = noticeDao.findById(id);
		if (p == null) throw ApiException.notFound("공지사항");
		noticeDao.increaseView(id);
		return p;
	}

	@Transactional
	public Post writeNotice(AuthMember admin, String title, String content, boolean pinned) {
		Post p = post(admin.memberId(), title, content);
		p.setPinned(pinned);
		noticeDao.insert(p);
		return noticeDao.findById(p.getId());
	}

	@Transactional
	public Post updateNotice(long id, String title, String content, boolean pinned) {
		Post p = noticeDao.findById(id);
		if (p == null) throw ApiException.notFound("공지사항");
		p.setTitle(title.strip());
		p.setContent(content.strip());
		p.setPinned(pinned);
		noticeDao.update(p);
		return noticeDao.findById(id);
	}

	public void deleteNotice(long id) {
		if (noticeDao.delete(id) == 0) throw ApiException.notFound("공지사항");
	}

	// ------------------------------------------------------------ 자유게시판
	public PageResult<Post> boards(String q, int page, int size) {
		return new PageResult<>(boardDao.findPage(q, size, PageResult.offset(page, size)), page, size, boardDao.count(q));
	}

	public Post board(long id, AuthMember viewer) {
		Post p = boardDao.findById(id);
		if (p == null || (p.isBlinded() && (viewer == null || !viewer.isAdmin()))) throw ApiException.notFound("게시글");
		boardDao.increaseView(id);
		return p;
	}

	@Transactional
	public Post writeBoard(AuthMember me, String title, String content) {
		Post p = post(me.memberId(), TextSafety.mask(title), TextSafety.mask(content));
		boardDao.insert(p);
		return boardDao.findById(p.getId());
	}

	@Transactional
	public Post updateBoard(long id, AuthMember me, String title, String content) {
		Post p = requireOwnBoard(id, me);
		p.setTitle(TextSafety.mask(title.strip()));
		p.setContent(TextSafety.mask(content.strip()));
		boardDao.update(p);
		return boardDao.findById(id);
	}

	public void deleteBoard(long id, AuthMember me) {
		requireOwnBoard(id, me);
		boardDao.delete(id);
	}

	private Post requireOwnBoard(long id, AuthMember me) {
		Post p = boardDao.findById(id);
		if (p == null) throw ApiException.notFound("게시글");
		if (!me.isAdmin() && !Objects.equals(p.getMemberId(), me.memberId())) throw ApiException.forbidden("작성자만 수정 · 삭제할 수 있습니다.");
		return p;
	}

	// ------------------------------------------------------------ 댓글 (사건 방청석 / 자유게시판)
	private void notifyComments(Comment comment) {
		if (comment != null && "CASE".equals(comment.getTargetType()))
			events.publishEvent(new CommentStream.Changed(comment.getTargetId()));
	}

	public List<Comment> comments(String targetType, long targetId, AuthMember viewer) {
		if ("CASE".equals(targetType)) recordService.requireAccess(targetId, viewer);
		return commentDao.findByTarget(requireTargetType(targetType), targetId);
	}

	@Transactional
	public Comment writeComment(AuthMember me, String targetType, long targetId, String content) {
		String type = requireTargetType(targetType);
		if ("CASE".equals(type)) recordService.requireAccess(targetId, me);
		if ("BOARD".equals(type)) {
			Post post = boardDao.findById(targetId);
			if (post == null || post.isBlinded()) throw ApiException.notFound("게시글");
		}
		Comment c = new Comment();
		c.setTargetType(type);
		c.setTargetId(targetId);
		c.setMemberId(me.memberId());
		c.setContent(TextSafety.scrub(TextSafety.mask(content.strip())));
		commentDao.insert(c);
		notifyComments(c);
		return c;
	}

	/** 댓글 수정 (F1312) - 작성자만. 가려진(신고 처리된) 댓글은 고칠 수 없습니다. */
	@Transactional
	public Comment updateComment(long id, AuthMember me, String content) {
		Comment c = commentDao.findById(id);
		if (c == null) throw ApiException.notFound("댓글");
		if (!Objects.equals(c.getMemberId(), me.memberId())) throw ApiException.forbidden("작성자만 수정할 수 있습니다.");
		if (c.isBlinded()) throw ApiException.conflict("신고 처리로 가려진 댓글은 고칠 수 없습니다.");
		commentDao.updateContent(id, TextSafety.scrub(TextSafety.mask(content.strip())));
		notifyComments(c);
		return commentDao.findById(id);
	}

	public void deleteComment(long id, AuthMember me) {
		Comment c = commentDao.findById(id);
		if (c == null) throw ApiException.notFound("댓글");
		if (!me.isAdmin() && !Objects.equals(c.getMemberId(), me.memberId())) throw ApiException.forbidden("작성자만 삭제할 수 있습니다.");
		commentDao.delete(id);
		notifyComments(c);
	}

	private static String requireTargetType(String type) {
		if (!List.of("CASE", "BOARD").contains(type)) throw ApiException.badRequest("targetType 은 CASE 또는 BOARD 입니다.");
		return type;
	}

	// ------------------------------------------------------------ QnA
	public PageResult<Qna> qnas(String status, int page, int size) {
		return new PageResult<>(qnaDao.findPage(status, size, PageResult.offset(page, size)), page, size, qnaDao.count(status));
	}

	public Qna qna(long id) {
		Qna q = qnaDao.findById(id);
		if (q == null) throw ApiException.notFound("질문");
		return q;
	}

	@Transactional
	public Qna ask(AuthMember me, String title, String content) {
		Qna q = new Qna();
		q.setMemberId(me.memberId());
		q.setTitle(TextSafety.mask(title.strip()));
		q.setContent(TextSafety.mask(content.strip()));
		qnaDao.insert(q);
		return qnaDao.findById(q.getQnaId());
	}

	@Transactional
	public Qna updateQna(long id, AuthMember me, String title, String content) {
		Qna q = requireOwnQna(id, me);
		if ("DONE".equals(q.getStatus()) && !me.isAdmin()) throw ApiException.conflict("답변이 달린 질문은 수정할 수 없습니다.");
		q.setTitle(TextSafety.mask(title.strip()));
		q.setContent(TextSafety.mask(content.strip()));
		qnaDao.update(q);
		return qnaDao.findById(id);
	}

	public void deleteQna(long id, AuthMember me) {
		requireOwnQna(id, me);
		qnaDao.delete(id);
	}

	@Transactional
	public Qna answer(long id, AuthMember admin, String answer) {
		qna(id);
		qnaDao.answer(id, answer.strip(), admin.memberId());
		return qnaDao.findById(id);
	}

	private Qna requireOwnQna(long id, AuthMember me) {
		Qna q = qna(id);
		if (!me.isAdmin() && !Objects.equals(q.getMemberId(), me.memberId())) throw ApiException.forbidden("작성자만 수정 · 삭제할 수 있습니다.");
		return q;
	}

	// ------------------------------------------------------------ 신고
	@Transactional
	public Report report(AuthMember me, String targetType, long targetId, String reason) {
		if (!List.of("CASE", "COMMENT", "BOARD").contains(targetType)) throw ApiException.badRequest("신고 대상이 올바르지 않습니다.");
		Report r = new Report();
		r.setReporterId(me.memberId());
		r.setTargetType(targetType);
		r.setTargetId(targetId);
		r.setReason(reason.strip());
		reportDao.insert(r);
		return r;
	}

	public List<Report> reports() {
		return reportDao.findRecent();
	}

	/** 관리자 처리: BLINDED 면 대상을 가리고, REJECTED 면 신고만 닫습니다. */
	@Transactional
	public void handleReport(long reportId, String status) {
		Report r = reportDao.findById(reportId);
		if (r == null) throw ApiException.notFound("신고");
		if (!List.of("BLINDED", "REJECTED").contains(status)) throw ApiException.badRequest("status 는 BLINDED 또는 REJECTED 입니다.");
		boolean blind = "BLINDED".equals(status);
		switch (r.getTargetType()) {
		case "CASE" -> caseDao.updateBlinded(r.getTargetId(), blind);
		case "BOARD" -> boardDao.updateBlinded(r.getTargetId(), blind);
		default -> {
			commentDao.updateBlinded(r.getTargetId(), blind);
			notifyComments(commentDao.findById(r.getTargetId()));
		}
		}
		reportDao.handle(reportId, status);
	}

	private static Post post(long memberId, String title, String content) {
		Post p = new Post();
		p.setMemberId(memberId);
		p.setTitle(title.strip());
		p.setContent(content.strip());
		return p;
	}
}
