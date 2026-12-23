package com.ssafy.court.controller;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.Login;
import com.ssafy.court.service.LiveJuryService;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.RequiredArgsConstructor;

/** 라이브 배심 (발표장 QR 투표) - 투표 자체는 기존 POST /api/cases/{id}/votes 를 씁니다. */
@RestController
@RequiredArgsConstructor
public class LiveController {

	public record OpenRequest(@NotNull Long caseId) {
	}

	public record JoinRequest(@Size(max = 30) String name) {
	}

	private final LiveJuryService live;

	@PostMapping("/api/cases/{id}/jurors")
	@ResponseStatus(HttpStatus.CREATED)
	public Map<String, Object> joinCase(@PathVariable long id, @Login(required = false) AuthMember viewer, HttpServletRequest request) {
		return live.joinCase(id, viewer, request.getRemoteAddr());
	}

	@PostMapping("/api/boards/{id}/commenters")
	@ResponseStatus(HttpStatus.CREATED)
	public Map<String, Object> joinBoard(@PathVariable long id, @Login(required = false) AuthMember viewer, HttpServletRequest request) {
		return live.joinBoard(id, viewer, request.getRemoteAddr());
	}

	@PostMapping("/api/live")
	@ResponseStatus(HttpStatus.CREATED)
	public Map<String, Object> create(@Login AuthMember me) {
		return live.create(me);
	}

	@PostMapping("/api/live/{code}/open")
	public Map<String, Object> open(@PathVariable String code, @Login AuthMember me, @Valid @RequestBody OpenRequest req) {
		return live.open(code.toUpperCase(), me, req.caseId());
	}

	@PostMapping("/api/live/{code}/close")
	public Map<String, Object> close(@PathVariable String code, @Login AuthMember me) {
		return live.close(code.toUpperCase(), me);
	}

	@PostMapping("/api/live/{code}/join")
	public Map<String, Object> join(@PathVariable String code, @Login(required = false) AuthMember viewer, @Valid @RequestBody JoinRequest req,
			HttpServletRequest request) {
		return live.join(code, req.name(), viewer, request.getRemoteAddr());
	}

	@GetMapping("/api/live/{code}/me")
	public Map<String, Object> me(@PathVariable String code, @Login AuthMember me) {
		return live.me(code, me);
	}

	@GetMapping("/api/live/{code}")
	public Map<String, Object> state(@PathVariable String code) {
		return live.snapshot(code);
	}

	@GetMapping(value = "/api/live/{code}/stream", produces = MediaType.TEXT_EVENT_STREAM_VALUE)
	public SseEmitter stream(@PathVariable String code) {
		return live.stream(code);
	}
}
