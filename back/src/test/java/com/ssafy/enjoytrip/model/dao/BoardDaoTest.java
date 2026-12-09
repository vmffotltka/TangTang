package com.ssafy.enjoytrip.model.dao;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dto.BoardCommentDto;
import com.ssafy.enjoytrip.model.dto.BoardDto;

/** BoardDao · BoardCommentDao (MyBatis 매퍼) - 더미 데이터 기준, 테스트마다 롤백 */
@SpringBootTest
@Transactional
class BoardDaoTest {

	@Autowired
	BoardDao boardDao;

	@Autowired
	BoardCommentDao commentDao;

	@Test
	@DisplayName("writeArticle: useGeneratedKeys 로 글번호가 DTO 에 채워짐")
	void writeArticle() {
		BoardDto board = new BoardDto("board", "매퍼 테스트", "내용");
		board.setMemberId("ssafy");
		assertEquals(1, boardDao.writeArticle(board));
		assertTrue(board.getArticleNo() > 0);

		BoardDto saved = boardDao.getArticle(board.getArticleNo());
		assertEquals("매퍼 테스트", saved.getSubject());
		assertEquals("김싸피", saved.getMemberName()); // v_board 의 작성자 이름
		assertEquals(0, saved.getCommentCount());
	}

	@Test
	@DisplayName("검색 동적 SQL: 제목 / 작성자(아이디·이름) / 검색어 없음")
	void search() {
		int all = boardDao.getTotalArticleCount("board", "title", "");
		int bySubject = boardDao.getTotalArticleCount("board", "title", "여수");
		int byWriterId = boardDao.getTotalArticleCount("board", "writer", "ssafy");
		int byWriterName = boardDao.getTotalArticleCount("board", "writer", "김싸피");

		assertTrue(all > bySubject && bySubject > 0);
		assertTrue(byWriterId > 0);
		assertEquals(byWriterId, byWriterName);

		List<BoardDto> list = boardDao.listArticle("board", "title", "여수", 0, 10);
		assertEquals(bySubject, list.size());
		assertTrue(list.stream().allMatch(b -> b.getSubject().contains("여수") && "board".equals(b.getBoardType())));
		// 최신 글부터
		assertTrue(list.get(0).getArticleNo() > list.get(list.size() - 1).getArticleNo());
	}

	@Test
	@DisplayName("listArticle: offset · size 로 페이지 나누기")
	void paging() {
		List<BoardDto> first = boardDao.listArticle("notice", null, null, 0, 2);
		List<BoardDto> second = boardDao.listArticle("notice", null, null, 2, 2);
		assertEquals(2, first.size());
		assertTrue(first.get(1).getArticleNo() > second.get(0).getArticleNo());
	}

	@Test
	void updateHitAndModify() {
		int hit = boardDao.getArticle(2).getHit();
		boardDao.updateHit(2);
		assertEquals(hit + 1, boardDao.getArticle(2).getHit());

		BoardDto change = new BoardDto(null, "수정 제목", "수정 내용");
		change.setArticleNo(2);
		assertEquals(1, boardDao.modifyArticle(change));
		assertEquals("수정 제목", boardDao.getArticle(2).getSubject());
	}

	@Test
	@DisplayName("댓글: 등록하면 번호가 채워지고 v_board 댓글 수가 늘어남, 글을 지우면 댓글도 삭제 (CASCADE)")
	void comments() {
		int before = boardDao.getArticle(2).getCommentCount();

		BoardCommentDto comment = new BoardCommentDto();
		comment.setArticleNo(2);
		comment.setMemberId("seoulite");
		comment.setContent("매퍼 테스트 댓글");
		assertEquals(1, commentDao.writeComment(comment));
		assertTrue(comment.getCommentId() > 0);

		assertEquals(before + 1, boardDao.getArticle(2).getCommentCount());
		BoardCommentDto saved = commentDao.getComment(comment.getCommentId());
		assertEquals("서울러", saved.getMemberName());
		assertEquals(comment.getCommentId(), commentDao.listComment(2).getLast().getCommentId());

		assertEquals(1, boardDao.deleteArticle(2));
		assertNull(boardDao.getArticle(2));
		assertNull(commentDao.getComment(comment.getCommentId()));
	}
}
