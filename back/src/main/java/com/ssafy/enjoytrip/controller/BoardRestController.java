package com.ssafy.enjoytrip.controller;

import java.util.List;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.model.dto.BoardCommentDto;
import com.ssafy.enjoytrip.model.dto.BoardDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.PageNavigation;
import com.ssafy.enjoytrip.model.dto.QnaAnswerDto;
import com.ssafy.enjoytrip.model.service.BoardService;

import lombok.RequiredArgsConstructor;

/**
 * 게시판 API - type: board(여행정보공유, F110) | notice(공지사항, F109) | qna(QnA)
 *   GET    /api/boards?type=&key=&word=&page=     목록 (본문 제외) + 글쓰기 가능 여부
 *   GET    /api/boards/latest?type=&count=        최근 글 (메인)
 *   GET    /api/boards/{no}?countHit=             상세 + 댓글 + QnA 답변 + 버튼 권한
 *   POST   /api/boards                            글쓰기 { type, subject, content, secret } → 201 { articleNo }
 *   PUT    /api/boards/{no}                       수정  { subject, content, secret }
 *   DELETE /api/boards/{no}                       삭제
 *   POST   /api/boards/{no}/comments              댓글 쓰기 { content } → 댓글 목록
 *   DELETE /api/boards/comments/{commentId}       댓글 삭제 → 댓글 목록
 *   PUT    /api/boards/{no}/answer                QnA 답변 등록 · 수정 { content } (관리자)
 *   DELETE /api/boards/{no}/answer                QnA 답변 삭제 (관리자)
 */
@RestController
@RequestMapping("/api/boards")
@RequiredArgsConstructor
public class BoardRestController {

	private static final int MAX_LATEST = 10;

	public record ArticleRequest(String type, String subject, String content, Boolean secret) {
	}

	public record ContentRequest(String content) {
	}

	public record ListResponse(PageNavigation<BoardDto> page, boolean canWrite) {
	}

	public record ArticleResponse(BoardDto article, List<BoardCommentDto> comments, QnaAnswerDto answer,
			boolean canModify, boolean canDelete, boolean canComment, boolean canAnswer) {
	}

	private final BoardService boardService;

	@GetMapping
	public ListResponse list(@RequestParam(defaultValue = "board") String type, @RequestParam(defaultValue = "title") String key,
			@RequestParam(defaultValue = "") String word, @RequestParam(defaultValue = "1") int page,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		String boardType = BoardService.boardType(type);
		String searchKey = "writer".equals(key) ? "writer" : "title";
		return new ListResponse(boardService.listArticle(boardType, searchKey, word.trim(), page),
				boardService.canWrite(boardType, user));
	}

	@GetMapping("/latest")
	public List<BoardDto> latest(@RequestParam(defaultValue = "board") String type, @RequestParam(defaultValue = "5") int count) {
		return boardService.latest(BoardService.boardType(type), Math.clamp(count, 1, MAX_LATEST));
	}

	@GetMapping("/{no}")
	public ArticleResponse view(@PathVariable int no, @RequestParam(defaultValue = "true") boolean countHit,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		BoardDto article = boardService.viewArticle(no, countHit, user);
		return new ArticleResponse(article,
				"board".equals(article.getBoardType()) ? boardService.listComments(no) : List.of(),
				article.isQna() ? boardService.getAnswer(no) : null,
				boardService.canModify(article, user), boardService.canDelete(article, user),
				boardService.canComment(article, user), boardService.canAnswer(article, user));
	}

	@PostMapping
	public ResponseEntity<Map<String, Integer>> write(@RequestBody ArticleRequest body,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		BoardDto board = new BoardDto(body.type(), body.subject(), body.content());
		board.setSecret(Boolean.TRUE.equals(body.secret()));
		int articleNo = boardService.writeArticle(board, user);
		return ResponseEntity.status(HttpStatus.CREATED).body(Map.of("articleNo", articleNo));
	}

	@PutMapping("/{no}")
	public Map<String, Integer> modify(@PathVariable int no, @RequestBody ArticleRequest body,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		BoardDto board = new BoardDto(null, body.subject(), body.content());
		board.setArticleNo(no);
		board.setSecret(Boolean.TRUE.equals(body.secret()));
		boardService.modifyArticle(board, user);
		return Map.of("articleNo", no);
	}

	@DeleteMapping("/{no}")
	public Map<String, Boolean> delete(@PathVariable int no,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		boardService.deleteArticle(no, user);
		return Map.of("deleted", true);
	}

	/* ---------- 댓글 ---------- */

	@PostMapping("/{no}/comments")
	public List<BoardCommentDto> writeComment(@PathVariable int no, @RequestBody ContentRequest body,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		boardService.writeComment(no, body.content(), user);
		return boardService.listComments(no);
	}

	@DeleteMapping("/comments/{commentId}")
	public List<BoardCommentDto> deleteComment(@PathVariable int commentId,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		int articleNo = boardService.deleteComment(commentId, user);
		return boardService.listComments(articleNo);
	}

	/* ---------- QnA 답변 ---------- */

	@PutMapping("/{no}/answer")
	public QnaAnswerDto saveAnswer(@PathVariable int no, @RequestBody ContentRequest body,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		return boardService.saveAnswer(no, body.content(), user);
	}

	@DeleteMapping("/{no}/answer")
	public Map<String, Boolean> deleteAnswer(@PathVariable int no,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		boardService.deleteAnswer(no, user);
		return Map.of("deleted", true);
	}
}
