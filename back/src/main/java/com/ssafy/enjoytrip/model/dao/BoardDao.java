package com.ssafy.enjoytrip.model.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.BoardDto;

/** board (조회는 작성자 이름 · 댓글 수가 있는 v_board) - SQL 은 resources/mappers/board.xml */
@Mapper
public interface BoardDao {

	/** 글 등록 - 발급된 글번호는 board.articleNo 에 채워짐 (useGeneratedKeys) */
	int writeArticle(BoardDto board);

	/** key: title(제목) | writer(작성자 아이디·이름), word 가 비어 있으면 전체 */
	List<BoardDto> listArticle(@Param("boardType") String boardType, @Param("key") String key,
			@Param("word") String word, @Param("offset") int offset, @Param("size") int size);

	int getTotalArticleCount(@Param("boardType") String boardType, @Param("key") String key, @Param("word") String word);

	BoardDto getArticle(int articleNo);

	int updateHit(int articleNo);

	int modifyArticle(BoardDto board);

	int deleteArticle(int articleNo);
}
