package com.ssafy.enjoytrip.controller;

import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.SessionAttribute;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.BoardDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.BoardService;

import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;

/**
 * 여행정보공유 게시판 (F110) + 공지사항 (F109) - JSP 화면 + PRG
 * type=notice 이면 공지사항 (관리자만 작성), 없으면 여행정보공유
 * 로그인·권한 확인은 BoardService 가 합니다. (로그인 안 했으면 user 가 null)
 */
@Controller
@RequestMapping("/board")
@RequiredArgsConstructor
public class BoardController {

	private static final String VIEWED_ARTICLES = "viewedArticles";

	private final BoardService boardService;

	private static String boardType(String type) {
		return "notice".equals(type) ? "notice" : "board";
	}

	private static void setBoardInfo(Model model, String boardType) {
		model.addAttribute("boardType", boardType);
		model.addAttribute("boardTitle", "notice".equals(boardType) ? "공지사항" : "여행정보공유");
		model.addAttribute("navKey", boardType);
	}

	// 목록 - 검색(제목/작성자), 페이지 번호는 URL 에 두어 뒤로 가기 시 유지
	@GetMapping({ "", "/list" })
	public String list(@RequestParam(required = false) String type, @RequestParam(required = false) String key,
			@RequestParam(defaultValue = "") String word, @RequestParam(defaultValue = "1") int page,
			@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user, Model model) {
		String boardType = boardType(type);
		String searchKey = "writer".equals(key) ? "writer" : "title";
		word = word.trim();
		setBoardInfo(model, boardType);
		model.addAttribute("key", searchKey);
		model.addAttribute("word", word);
		model.addAttribute("page", boardService.listArticle(boardType, searchKey, word, page));
		model.addAttribute("canWrite", boardService.canWrite(boardType, user));
		return "board/list";
	}

	@GetMapping("/view")
	public String view(@RequestParam int no, @SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user,
			HttpSession session, Model model) {
		BoardDto article = boardService.viewArticle(no, firstViewInSession(session, no));
		setBoardInfo(model, article.getBoardType());
		model.addAttribute("article", article);
		model.addAttribute("isWriter", user != null && user.getMemberId().equals(article.getMemberId()));
		model.addAttribute("canDelete", user != null && (user.getMemberId().equals(article.getMemberId()) || user.isAdmin()));
		model.addAttribute("comments", boardService.listComments(no));
		model.addAttribute("canComment", boardService.canComment(article, user));
		return "board/view";
	}

	// 같은 세션에서 같은 글을 다시 열면(새로고침, 댓글 작성 후 이동) 조회수를 올리지 않음
	@SuppressWarnings("unchecked")
	private static boolean firstViewInSession(HttpSession session, int articleNo) {
		Set<Integer> viewed = (Set<Integer>) session.getAttribute(VIEWED_ARTICLES);
		if (viewed == null) {
			viewed = ConcurrentHashMap.newKeySet();
			session.setAttribute(VIEWED_ARTICLES, viewed);
		}
		return viewed.add(articleNo);
	}

	@GetMapping("/write")
	public String writeForm(@RequestParam(required = false) String type,
			@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user, HttpSession session, Model model) {
		String boardType = boardType(type);
		if (!boardService.canWrite(boardType, user)) {
			session.setAttribute(SessionConst.FLASH, user == null ? "로그인 후 글을 쓸 수 있습니다." : "공지사항은 관리자만 작성할 수 있습니다.");
			return "redirect:" + listPath(boardType);
		}
		setBoardInfo(model, boardType);
		return "board/write";
	}

	@PostMapping("/write")
	public String write(@RequestParam(required = false) String type, @RequestParam(required = false) String subject,
			@RequestParam(required = false) String content,
			@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user) {
		int articleNo = boardService.writeArticle(new BoardDto(boardType(type), subject, content), user);
		return "redirect:/board/view?no=" + articleNo;
	}

	@GetMapping("/modify")
	public String modifyForm(@RequestParam int no, @SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user,
			Model model) {
		BoardDto article = boardService.getArticle(no);
		if (user == null || !user.getMemberId().equals(article.getMemberId())) {
			throw ServiceException.forbidden("작성자만 수정할 수 있습니다.");
		}
		setBoardInfo(model, article.getBoardType());
		model.addAttribute("article", article);
		return "board/write";
	}

	@PostMapping("/modify")
	public String modify(@RequestParam int no, @RequestParam(required = false) String subject,
			@RequestParam(required = false) String content,
			@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user) {
		BoardDto board = new BoardDto(null, subject, content);
		board.setArticleNo(no);
		boardService.modifyArticle(board, user);
		return "redirect:/board/view?no=" + no;
	}

	@PostMapping("/delete")
	public String delete(@RequestParam int no, @SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user,
			HttpSession session) {
		BoardDto article = boardService.getArticle(no);
		boardService.deleteArticle(no, user);
		session.setAttribute(SessionConst.FLASH, "삭제되었습니다.");
		return "redirect:" + listPath(article.getBoardType());
	}

	/* ---------- 댓글 ---------- */

	@PostMapping("/comment/write")
	public String writeComment(@RequestParam int no, @RequestParam(required = false) String content,
			@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user) {
		boardService.writeComment(no, content, user);
		return "redirect:/board/view?no=" + no + "#comments";
	}

	@PostMapping("/comment/delete")
	public String deleteComment(@RequestParam int commentId,
			@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user, HttpSession session) {
		int articleNo = boardService.deleteComment(commentId, user);
		session.setAttribute(SessionConst.FLASH, "댓글을 삭제했습니다.");
		return "redirect:/board/view?no=" + articleNo + "#comments";
	}

	private static String listPath(String boardType) {
		return "/board/list" + ("notice".equals(boardType) ? "?type=notice" : "");
	}
}
