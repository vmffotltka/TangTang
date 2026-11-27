package com.ssafy.enjoytrip.model.service;

import java.util.List;

import com.ssafy.enjoytrip.model.dto.BoardCommentDto;
import com.ssafy.enjoytrip.model.dto.BoardDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.PageNavigation;

public interface BoardService {

	int PAGE_SIZE = 10;
	int NAVI_SIZE = 10;

	PageNavigation<BoardDto> listArticle(String boardType, String key, String word, int page);

	/** 최근 글 (메인 화면) */
	List<BoardDto> latest(String boardType, int count);

	BoardDto getArticle(int articleNo);

	/** 상세보기 - countHit 이면 조회수 1 증가 후 조회 (같은 세션에서 다시 보면 증가하지 않음) */
	BoardDto viewArticle(int articleNo, boolean countHit);

	boolean canWrite(String boardType, MemberDto user);

	/** 글 등록 후 글번호 반환 */
	int writeArticle(BoardDto board, MemberDto user);

	void modifyArticle(BoardDto board, MemberDto user);

	void deleteArticle(int articleNo, MemberDto user);

	/* ---------- 댓글 (board_comment) ---------- */

	int MAX_COMMENT_LENGTH = 500;

	List<BoardCommentDto> listComments(int articleNo);

	/** 여행정보공유 글에만 댓글을 달 수 있음 (공지사항 제외) */
	boolean canComment(BoardDto article, MemberDto user);

	void writeComment(int articleNo, String content, MemberDto user);

	/** 댓글 삭제 (작성자 또는 관리자) 후 그 댓글의 글 번호 반환 */
	int deleteComment(int commentId, MemberDto user);
}
