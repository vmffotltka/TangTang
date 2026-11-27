package com.ssafy.enjoytrip.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;
import com.ssafy.enjoytrip.model.service.WorldcupCourseService;
import com.ssafy.enjoytrip.model.service.WorldcupPreferences;
import com.ssafy.enjoytrip.model.service.WorldcupService;
import com.ssafy.enjoytrip.model.service.WorldcupTournament;

import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/worldcup")
@RequiredArgsConstructor
public class WorldcupRestController {

	private static final String SESSION_KEY = "worldcup.current";
	private final WorldcupService worldcupService;
	private final WorldcupCourseService courseService;

	@GetMapping("/options")
	public List<Question> options() {
		return WorldcupPreferences.questions();
	}

	@GetMapping("/current")
	public State current(HttpSession session) {
		synchronized (session) {
			WorldcupTournament tournament = (WorldcupTournament) session.getAttribute(SESSION_KEY);
			return tournament == null ? null : tournament.state();
		}
	}

	@PostMapping
	public State start(@RequestBody StartRequest request, HttpSession session) {
		synchronized (session) {
			WorldcupTournament tournament = worldcupService.start(request);
			session.setAttribute(SESSION_KEY, tournament);
			return tournament.state();
		}
	}

	@PostMapping("/votes")
	public State vote(@RequestBody VoteRequest request, HttpSession session) {
		synchronized (session) {
			return required(session).choose(request);
		}
	}

	@PostMapping("/undo")
	public State undo(@RequestBody UndoRequest request, HttpSession session) {
		synchronized (session) {
			return required(session).undo(request);
		}
	}

	/** 우선순위 순서의 관광지로 일차별 여행 코스를 만듭니다. 리포트를 브라우저에서 다시 열어도 쓸 수 있도록 세션에 의존하지 않습니다. */
	@PostMapping("/course")
	public Course course(@RequestBody CourseRequest request) {
		return courseService.plan(request);
	}

	@PostMapping("/report")
	public Report report(@RequestParam String id, HttpSession session) {
		synchronized (session) {
			WorldcupTournament tournament = required(session);
			if (!tournament.id().equals(id)) throw ServiceException.notFound("현재 브라우저의 월드컵이 아니에요. 저장한 리포트를 확인해주세요.");
			return worldcupService.report(tournament);
		}
	}

	private WorldcupTournament required(HttpSession session) {
		WorldcupTournament tournament = (WorldcupTournament) session.getAttribute(SESSION_KEY);
		if (tournament == null) throw new ServiceException(410, "진행 중인 월드컵이 만료되었어요. 새로운 월드컵을 시작해주세요.");
		return tournament;
	}
}
