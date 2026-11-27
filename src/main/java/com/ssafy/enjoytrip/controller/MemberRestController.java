package com.ssafy.enjoytrip.controller;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.MemberForm;
import com.ssafy.enjoytrip.model.service.MemberService;

import lombok.RequiredArgsConstructor;

/** 회원 관리 API (F107) - 회원가입 모달(auth.js)에서 호출 */
@RestController
@RequestMapping("/api/members")
@RequiredArgsConstructor
public class MemberRestController {

	private final MemberService memberService;

	/** 회원가입 → 201 { id, name } / 입력값 오류 → 400 { message, errors: { 입력칸: 메시지 } } */
	@PostMapping
	public ResponseEntity<Map<String, Object>> join(@ModelAttribute MemberForm form) {
		MemberDto member = form.toMember();
		Map<String, String> errors = memberService.join(member, form.getPasswordConfirm());
		if (!errors.isEmpty()) {
			return ResponseEntity.badRequest().body(Map.of("message", "입력값을 확인하세요.", "errors", errors));
		}
		return ResponseEntity.status(HttpStatus.CREATED)
				.body(Map.of("id", member.getMemberId(), "name", member.getMemberName()));
	}

	/** 아이디 사용 가능 여부 → { available } */
	@GetMapping("/{memberId}/available")
	public Map<String, Boolean> available(@PathVariable String memberId) {
		return Map.of("available", !memberService.isDuplicated(memberId.trim()));
	}
}
