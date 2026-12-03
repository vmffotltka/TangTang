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
import com.ssafy.enjoytrip.model.service.WorldcupStore;
import com.ssafy.enjoytrip.model.service.WorldcupTournament;

import lombok.RequiredArgsConstructor;

/**
 * 여행지 월드컵 API (AI 취향 분석)
 *   GET  /api/worldcup/options           취향 질문 12개
 *   GET  /api/worldcup/current?id=       진행 중인 대진 (없거나 만료됐으면 빈 응답)
 *   POST /api/worldcup                   시작 { preferences, sidoCode, size } → 대진 상태 (id 포함)
 *   POST /api/worldcup/votes             선택 { id, matchIndex, winnerId }
 *   POST /api/worldcup/undo              이전 경기로 { id }
 *   POST /api/worldcup/report?id=        결승까지 고른 뒤 취향 리포트
 *   POST /api/worldcup/course            리포트의 관광지로 일차별 여행 코스
 * 대진은 HttpSession 대신 WorldcupStore 에 id 로 보관합니다. (JWT 무상태 API)
 */
@RestController
@RequestMapping("/api/worldcup")
@RequiredArgsConstructor
public class WorldcupRestController {

	private final WorldcupService worldcupService;
	private final WorldcupCourseService courseService;
	private final WorldcupStore store;

	@GetMapping("/options")
	public List<Question> options() {
		return WorldcupPreferences.questions();
	}

	@GetMapping("/current")
	public State current(@RequestParam(defaultValue = "") String id) {
		WorldcupTournament tournament = store.find(id);
		return tournament == null ? null : tournament.state();
	}

	@PostMapping
	public State start(@RequestBody StartRequest request) {
		WorldcupTournament tournament = worldcupService.start(request);
		store.save(tournament);
		return tournament.state();
	}

	@PostMapping("/votes")
	public State vote(@RequestBody VoteRequest request) {
		return required(request.id()).choose(request);
	}

	@PostMapping("/undo")
	public State undo(@RequestBody UndoRequest request) {
		return required(request.id()).undo(request);
	}

	/** 우선순위 순서의 관광지로 일차별 여행 코스를 만듭니다. 리포트를 브라우저에서 다시 열어도 쓸 수 있도록 대진에 의존하지 않습니다. */
	@PostMapping("/course")
	public Course course(@RequestBody CourseRequest request) {
		return courseService.plan(request);
	}

	@PostMapping("/report")
	public Report report(@RequestParam String id) {
		return worldcupService.report(required(id));
	}

	private WorldcupTournament required(String id) {
		WorldcupTournament tournament = store.find(id);
		if (tournament == null) throw new ServiceException(410, "진행 중인 월드컵이 만료되었어요. 새로운 월드컵을 시작해주세요.");
		return tournament;
	}
}
