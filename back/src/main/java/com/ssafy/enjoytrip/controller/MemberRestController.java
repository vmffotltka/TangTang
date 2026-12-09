package com.ssafy.enjoytrip.controller;

import java.util.List;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.MemberForm;
import com.ssafy.enjoytrip.model.service.AuthService;
import com.ssafy.enjoytrip.model.service.MemberService;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;

/**
 * 회원 관리 API (F107) - 입력값 오류는 400 { message, errors: { 입력칸: 메시지 } }
 *   POST   /api/members                      회원가입
 *   GET    /api/members/{id}/available       아이디 사용 가능 여부
 *   GET    /api/members/email-domains        이메일 도메인 목록
 *   GET    /api/members/me                   내 정보            (로그인)
 *   PUT    /api/members/me                   내 정보 수정 → { member, accessToken }
 *   DELETE /api/members/me                   탈퇴
 */
@RestController
@RequestMapping("/api/members")
@RequiredArgsConstructor
public class MemberRestController {

	private final MemberService memberService;
	private final AuthService authService;

	@PostMapping
	public ResponseEntity<Map<String, Object>> join(@RequestBody MemberForm form) {
		MemberDto member = form.toMember();
		Map<String, String> errors = memberService.join(member, form.getPasswordConfirm());
		if (!errors.isEmpty()) return invalid(errors);
		return ResponseEntity.status(HttpStatus.CREATED)
				.body(Map.of("id", member.getMemberId(), "name", member.getMemberName()));
	}

	@GetMapping("/{memberId}/available")
	public Map<String, Boolean> available(@PathVariable String memberId) {
		return Map.of("available", !memberService.isDuplicated(memberId.trim()));
	}

	@GetMapping("/email-domains")
	public List<String> emailDomains() {
		return MemberService.EMAIL_DOMAINS;
	}

	@GetMapping("/me")
	public MemberDto me(@RequestAttribute(AuthConst.LOGIN_USER) MemberDto user) {
		return memberService.getMember(user.getMemberId());
	}

	@PutMapping("/me")
	public ResponseEntity<Map<String, Object>> modify(@RequestAttribute(AuthConst.LOGIN_USER) MemberDto user,
			@RequestBody MemberForm form) {
		MemberDto member = form.toMember();
		member.setMemberId(user.getMemberId());
		Map<String, String> errors = memberService.modify(member, form.getPasswordConfirm());
		if (!errors.isEmpty()) return invalid(errors);

		// 이름이 바뀌면 토큰의 이름도 바뀌어야 하므로 새 Access Token 을 함께 보냄
		return ResponseEntity.ok(Map.of("member", memberService.getMember(user.getMemberId()),
				"accessToken", authService.reissueAccessToken(user.getMemberId())));
	}

	@DeleteMapping("/me")
	public Map<String, Boolean> withdraw(@RequestAttribute(AuthConst.LOGIN_USER) MemberDto user,
			HttpServletRequest request, HttpServletResponse response) {
		memberService.withdraw(user.getMemberId()); // Refresh Token 은 FK ON DELETE CASCADE 로 함께 삭제
		AuthRestController.clearRefreshCookie(request, response);
		return Map.of("deleted", true);
	}

	private static ResponseEntity<Map<String, Object>> invalid(Map<String, String> errors) {
		return ResponseEntity.badRequest().body(Map.of("message", "입력값을 확인하세요.", "errors", errors));
	}
}
