package com.ssafy.enjoytrip.model.service;

import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.BoardCommentDao;
import com.ssafy.enjoytrip.model.dao.BoardDao;
import com.ssafy.enjoytrip.model.dto.BoardCommentDto;
import com.ssafy.enjoytrip.model.dto.BoardDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.PageNavigation;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class BoardServiceImpl implements BoardService {

	private final BoardDao boardDao;
	private final BoardCommentDao commentDao;

	@Override
	public PageNavigation<BoardDto> listArticle(String boardType, String key, String word, int page) {
		int total = boardDao.getTotalArticleCount(boardType, key, word);
		int current = PageNavigation.clampPage(page, total, PAGE_SIZE);
		List<BoardDto> list = boardDao.listArticle(boardType, key, word, (current - 1) * PAGE_SIZE, PAGE_SIZE);
		return new PageNavigation<>(list, current, total, PAGE_SIZE, NAVI_SIZE);
	}

	@Override
	public List<BoardDto> latest(String boardType, int count) {
		return boardDao.listArticle(boardType, null, null, 0, count);
	}

	@Override
	public BoardDto getArticle(int articleNo) {
		BoardDto board = boardDao.getArticle(articleNo);
		if (board == null) throw ServiceException.notFound("존재하지 않는 글입니다.");
		return board;
	}

	@Override
	@Transactional
	public BoardDto viewArticle(int articleNo, boolean countHit) {
		BoardDto article = getArticle(articleNo);
		if (!countHit) return article;
		boardDao.updateHit(articleNo);
		return getArticle(articleNo);
	}

	// 공지사항은 관리자만, 여행정보공유는 로그인한 회원 누구나
	@Override
	public boolean canWrite(String boardType, MemberDto user) {
		if (user == null) return false;
		return !"notice".equals(boardType) || user.isAdmin();
	}

	@Override
	@Transactional
	public int writeArticle(BoardDto board, MemberDto user) {
		if (user == null) throw ServiceException.unauthorized();
		if (!canWrite(board.getBoardType(), user)) throw ServiceException.forbidden("공지사항은 관리자만 작성할 수 있습니다.");
		validate(board);
		board.setMemberId(user.getMemberId());
		boardDao.writeArticle(board);
		return board.getArticleNo();
	}

	@Override
	@Transactional
	public void modifyArticle(BoardDto board, MemberDto user) {
		BoardDto saved = getArticle(board.getArticleNo());
		if (user == null) throw ServiceException.unauthorized();
		if (!saved.getMemberId().equals(user.getMemberId())) throw ServiceException.forbidden("작성자만 수정할 수 있습니다.");
		validate(board);
		boardDao.modifyArticle(board);
	}

	// 작성자 본인 또는 관리자(규칙 위반 글 삭제)
	@Override
	@Transactional
	public void deleteArticle(int articleNo, MemberDto user) {
		BoardDto saved = getArticle(articleNo);
		if (user == null) throw ServiceException.unauthorized();
		if (!saved.getMemberId().equals(user.getMemberId()) && !user.isAdmin()) {
			throw ServiceException.forbidden("작성자만 삭제할 수 있습니다.");
		}
		boardDao.deleteArticle(articleNo);
	}

	/* ---------- 댓글 ---------- */

	@Override
	public List<BoardCommentDto> listComments(int articleNo) {
		return commentDao.listComment(articleNo);
	}

	@Override
	public boolean canComment(BoardDto article, MemberDto user) {
		return user != null && !article.isNotice();
	}

	@Override
	@Transactional
	public void writeComment(int articleNo, String content, MemberDto user) {
		if (user == null) throw ServiceException.unauthorized();
		BoardDto article = getArticle(articleNo);
		if (!canComment(article, user)) throw ServiceException.forbidden("공지사항에는 댓글을 달 수 없습니다.");
		String text = content == null ? "" : content.trim();
		if (text.isEmpty()) throw ServiceException.badRequest("댓글 내용을 입력하세요.");
		if (text.length() > MAX_COMMENT_LENGTH) throw ServiceException.badRequest("댓글은 " + MAX_COMMENT_LENGTH + "자 이하로 입력하세요.");

		BoardCommentDto comment = new BoardCommentDto();
		comment.setArticleNo(articleNo);
		comment.setMemberId(user.getMemberId());
		comment.setContent(text);
		commentDao.writeComment(comment);
	}

	@Override
	@Transactional
	public int deleteComment(int commentId, MemberDto user) {
		if (user == null) throw ServiceException.unauthorized();
		BoardCommentDto saved = commentDao.getComment(commentId);
		if (saved == null) throw ServiceException.notFound("존재하지 않는 댓글입니다.");
		if (!saved.getMemberId().equals(user.getMemberId()) && !user.isAdmin()) {
			throw ServiceException.forbidden("내가 쓴 댓글만 삭제할 수 있습니다.");
		}
		commentDao.deleteComment(commentId);
		return saved.getArticleNo();
	}

	private static void validate(BoardDto board) {
		String subject = board.getSubject() == null ? "" : board.getSubject().trim();
		String content = board.getContent() == null ? "" : board.getContent().trim();
		if (subject.isEmpty() || content.isEmpty()) throw ServiceException.badRequest("제목과 내용을 입력하세요.");
		if (subject.length() > 100) throw ServiceException.badRequest("제목은 100자 이하로 입력하세요.");
		if (content.length() > 10000) throw ServiceException.badRequest("내용은 10,000자 이하로 입력하세요.");
		board.setSubject(subject);
		board.setContent(content);
	}
}
