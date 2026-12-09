package com.ssafy.enjoytrip.model.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;

import com.ssafy.enjoytrip.model.dto.BoardCommentDto;

/** board_comment - SQL 은 resources/mappers/board-comment.xml */
@Mapper
public interface BoardCommentDao {

	/** 글의 댓글 (작성순) */
	List<BoardCommentDto> listComment(int articleNo);

	BoardCommentDto getComment(int commentId);

	/** 댓글 등록 - 발급된 번호는 comment.commentId 에 채워짐 */
	int writeComment(BoardCommentDto comment);

	int deleteComment(int commentId);
}
