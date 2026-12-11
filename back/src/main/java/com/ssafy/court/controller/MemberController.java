package com.ssafy.court.controller;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.JwtProvider;
import com.ssafy.court.auth.Login;
import com.ssafy.court.auth.LoginArgumentResolver;
import com.ssafy.court.domain.Member;
import com.ssafy.court.service.MemberService;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.RequiredArgsConstructor;

/** 회원 (F01, F03) · 로그인 (F02) */
@RestController
@RequiredArgsConstructor
public class MemberController {

	public record SignupRequest(@NotBlank @Email(message = "이메일 형식이 아닙니다.") String email,
			@NotBlank @Size(min = 8, max = 50, message = "비밀번호는 8자 이상이어야 합니다.") String password,
			@NotBlank @Size(min = 2, max = 12, message = "닉네임은 2~12자입니다.") String nickname,
			@Size(max = 60, message = "한 줄 소개는 60자 이내입니다.") String bio) {
	}

	public record LoginRequest(@NotBlank String email, @NotBlank String password) {
	}

	public record ResetRequest(@NotBlank String email, @NotBlank String nickname) {
	}

	public record UpdateRequest(@Size(min = 2, max = 12, message = "닉네임은 2~12자입니다.") String nickname,
			@Size(max = 60, message = "한 줄 소개는 60자 이내입니다.") String bio, String currentPassword, String newPassword) {
	}

	public record WithdrawRequest(String password) {
	}

	private final MemberService memberService;
	private final JwtProvider jwtProvider;

	@PostMapping("/api/members")
	@ResponseStatus(HttpStatus.CREATED)
	public Member signup(@Valid @RequestBody SignupRequest req) {
		return memberService.signup(req.email(), req.password(), req.nickname(), req.bio());
	}

	@PostMapping("/api/auth/login")
	public Map<String, Object> login(@Valid @RequestBody LoginRequest req) {
		return memberService.login(req.email(), req.password());
	}

	@PostMapping("/api/auth/logout")
	public Map<String, Object> logout(@Login AuthMember me, @RequestHeader("Authorization") String authorization) {
		jwtProvider.revoke(LoginArgumentResolver.bearer(authorization));
		return Map.of("ok", true);
	}

	@PostMapping("/api/auth/password-reset")
	public Map<String, Object> resetPassword(@Valid @RequestBody ResetRequest req) {
		return Map.of("temporaryPassword", memberService.resetPassword(req.email(), req.nickname()));
	}

	@GetMapping("/api/members/me")
	public Map<String, Object> me(@Login AuthMember me) {
		return memberService.myPage(me.memberId());
	}

	@PutMapping("/api/members/me")
	public Member update(@Login AuthMember me, @Valid @RequestBody UpdateRequest req) {
		return memberService.update(me.memberId(), req.nickname(), req.bio(), req.currentPassword(), req.newPassword());
	}

	@DeleteMapping("/api/members/me")
	public Map<String, Object> withdraw(@Login AuthMember me, @RequestBody WithdrawRequest req,
			@RequestHeader("Authorization") String authorization) {
		memberService.withdraw(me.memberId(), req.password());
		jwtProvider.revoke(LoginArgumentResolver.bearer(authorization));
		return Map.of("ok", true);
	}
}
