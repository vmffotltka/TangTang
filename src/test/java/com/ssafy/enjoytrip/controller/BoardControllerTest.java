package com.ssafy.enjoytrip.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.model;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.request;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.view;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dao.BoardCommentDao;
import com.ssafy.enjoytrip.model.dao.BoardDao;
import com.ssafy.enjoytrip.model.dto.BoardCommentDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;

/** 게시판 화면 컨트롤러 - 권한 · PRG · 조회수 (JSP 는 렌더링하지 않고 뷰 이름만 확인), 테스트마다 롤백 */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class BoardControllerTest {

	@Autowired
	MockMvc mvc;

	@Autowired
	BoardDao boardDao;

	@Autowired
	BoardCommentDao commentDao;

	private static MockHttpSession loginAs(String id, String role) {
		MockHttpSession session = new MockHttpSession();
		session.setAttribute(SessionConst.LOGIN_USER, MemberDto.builder().memberId(id).memberName(id).role(role).build());
		return session;
	}

	@Test
	void list() throws Exception {
		mvc.perform(get("/board/list").param("type", "notice"))
				.andExpect(status().isOk())
				.andExpect(view().name("board/list"))
				.andExpect(model().attribute("boardTitle", "공지사항"))
				.andExpect(model().attribute("canWrite", false));
	}

	@Test
	@DisplayName("로그인 안 하고 글쓰기 화면 → 알림 + 목록으로")
	void writeFormNeedsLogin() throws Exception {
		mvc.perform(get("/board/write"))
				.andExpect(redirectedUrl("/board/list"))
				.andExpect(request().sessionAttribute(SessionConst.FLASH, "로그인 후 글을 쓸 수 있습니다."));
	}

	@Test
	@DisplayName("일반 회원은 공지사항 작성 불가 (403 오류 화면)")
	void noticeOnlyAdmin() throws Exception {
		mvc.perform(post("/board/write").session(loginAs("ssafy", "user"))
				.param("type", "notice").param("subject", "공지").param("content", "내용"))
				.andExpect(status().isForbidden())
				.andExpect(view().name("error/error"));
	}

	@Test
	@DisplayName("글 작성 → 상세로 redirect (PRG)")
	void write() throws Exception {
		mvc.perform(post("/board/write").session(loginAs("ssafy", "user")).param("subject", "MockMvc 글").param("content", "내용"))
				.andExpect(status().is3xxRedirection())
				.andExpect(result -> assertEquals(true, result.getResponse().getRedirectedUrl().startsWith("/board/view?no=")));
	}

	@Test
	@DisplayName("같은 세션에서 다시 보면 조회수가 오르지 않음")
	void hitOncePerSession() throws Exception {
		int hit = boardDao.getArticle(2).getHit();
		MockHttpSession session = new MockHttpSession();
		mvc.perform(get("/board/view").param("no", "2").session(session)).andExpect(view().name("board/view"));
		mvc.perform(get("/board/view").param("no", "2").session(session)).andExpect(status().isOk());
		assertEquals(hit + 1, boardDao.getArticle(2).getHit());
	}

	@Test
	@DisplayName("없는 글 → 404, 잘못된 글번호 → 400")
	void errors() throws Exception {
		mvc.perform(get("/board/view").param("no", "999999")).andExpect(status().isNotFound());
		mvc.perform(get("/board/view").param("no", "abc")).andExpect(status().isBadRequest());
	}

	@Test
	@DisplayName("공지사항에는 댓글 불가, 남의 댓글은 삭제 불가")
	void commentPermission() throws Exception {
		mvc.perform(post("/board/comment/write").session(loginAs("ssafy", "user")).param("no", "1").param("content", "댓글"))
				.andExpect(status().isForbidden());
		mvc.perform(post("/board/comment/write").session(loginAs("ssafy", "user")).param("no", "2").param("content", "댓글"))
				.andExpect(redirectedUrl("/board/view?no=2#comments"));
		BoardCommentDto others = commentDao.listComment(2).stream()
				.filter(c -> !"seoulite".equals(c.getMemberId())).findFirst().orElseThrow();
		mvc.perform(post("/board/comment/delete").session(loginAs("seoulite", "user"))
				.param("commentId", String.valueOf(others.getCommentId())))
				.andExpect(status().isForbidden());
	}
}
