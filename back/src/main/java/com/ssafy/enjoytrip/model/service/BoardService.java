package com.ssafy.enjoytrip.model.service;

import java.util.List;

import com.ssafy.enjoytrip.model.dto.BoardCommentDto;
import com.ssafy.enjoytrip.model.dto.BoardDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.PageNavigation;
import com.ssafy.enjoytrip.model.dto.QnaAnswerDto;

/**
 * 게시판 - 여행정보공유(board, F110) · 공지사항(notice, F109) · QnA(qna)
 * 권한: 공지사항 쓰기는 관리자, 나머지는 로그인 회원 / 수정은 작성자 / 삭제는 작성자 · 관리자
 *       QnA 비밀글은 작성자 · 관리자만 열람, QnA 답변은 관리자
 */
public interface BoardService {

	int PAGE_SIZE = 10;
	int NAVI_SIZE = 10;
	int MAX_COMMENT_LENGTH = 500;
	int MAX_ANSWER_LENGTH = 5000;

	/** 게시판 종류 이름 정리 (모르는 값은 여행정보공유) */
	static String boardType(String type) {
		return "notice".equals(type) || "qna".equals(type) ? type : "board";
	}

	/** 목록 (본문 제외) */
	PageNavigation<BoardDto> listArticle(String boardType, String key, String word, int page);

	/** 최근 글 (메인 화면) */
	List<BoardDto> latest(String boardType, int count);

	BoardDto getArticle(int articleNo);

	/** 상세보기 - 비밀글 권한 확인, countHit 이면 조회수 1 증가 */
	BoardDto viewArticle(int articleNo, boolean countHit, MemberDto user);

	boolean canWrite(String boardType, MemberDto user);

	boolean canRead(BoardDto article, MemberDto user);

	boolean canModify(BoardDto article, MemberDto user);

	boolean canDelete(BoardDto article, MemberDto user);

	/** 여행정보공유 글에만 댓글 (공지사항 · QnA 제외) */
	boolean canComment(BoardDto article, MemberDto user);

	/** QnA 답변은 관리자만 */
	boolean canAnswer(BoardDto article, MemberDto user);

	/** 글 등록 후 글번호 반환 */
	int writeArticle(BoardDto board, MemberDto user);

	void modifyArticle(BoardDto board, MemberDto user);

	void deleteArticle(int articleNo, MemberDto user);

	/* ---------- 댓글 (board_comment) ---------- */

	List<BoardCommentDto> listComments(int articleNo);

	void writeComment(int articleNo, String content, MemberDto user);

	/** 댓글 삭제 (작성자 또는 관리자) 후 그 댓글의 글 번호 반환 */
	int deleteComment(int commentId, MemberDto user);

	/* ---------- QnA 답변 (qna_answer) ---------- */

	/** 답변, 없으면 null */
	QnaAnswerDto getAnswer(int articleNo);

	/** 답변 등록 · 수정 (관리자) 후 저장된 답변 */
	QnaAnswerDto saveAnswer(int articleNo, String content, MemberDto user);

	void deleteAnswer(int articleNo, MemberDto user);
}
