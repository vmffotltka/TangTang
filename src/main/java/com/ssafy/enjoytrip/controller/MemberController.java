package com.ssafy.enjoytrip.controller;

import java.util.Map;

import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseCookie;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.bind.annotation.SessionAttribute;

import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.MemberForm;
import com.ssafy.enjoytrip.model.service.MemberService;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;

/**
 * 회원 화면 (F107) - 마이페이지 · 수정 · 탈퇴 · 로그아웃 (JSP + PRG)
 * 로그인 확인은 LoginInterceptor 가 합니다. (MvcConfigurer)
 */
@Controller
@RequestMapping("/member")
@RequiredArgsConstructor
public class MemberController {

	private final MemberService memberService;

	@GetMapping("/mypage")
	public String mypage(@SessionAttribute(SessionConst.LOGIN_USER) MemberDto user, Model model) {
		model.addAttribute("member", memberService.getMember(user.getMemberId()));
		model.addAttribute("emailDomains", MemberService.EMAIL_DOMAINS);
		return "member/mypage";
	}

	@PostMapping("/modify")
	public String modify(@SessionAttribute(SessionConst.LOGIN_USER) MemberDto user, @ModelAttribute MemberForm form,
			Model model, HttpSession session, HttpServletResponse response) {
		MemberDto member = form.toMember();
		member.setMemberId(user.getMemberId());

		Map<String, String> errors = memberService.modify(member, form.getPasswordConfirm());
		if (!errors.isEmpty()) {
			// 입력한 값과 오류를 그대로 보여줌
			member.setJoinDate(memberService.getMember(user.getMemberId()).getJoinDate());
			member.setMemberPassword(null);
			model.addAttribute("member", member);
			model.addAttribute("errors", errors);
			model.addAttribute("emailDomains", MemberService.EMAIL_DOMAINS);
			response.setStatus(HttpStatus.BAD_REQUEST.value());
			return "member/mypage";
		}

		session.setAttribute(SessionConst.LOGIN_USER, memberService.getMember(user.getMemberId()));
		session.setAttribute(SessionConst.FLASH, "회원정보가 수정되었습니다.");
		return "redirect:/member/mypage";
	}

	@PostMapping("/delete")
	public String delete(@SessionAttribute(SessionConst.LOGIN_USER) MemberDto user, HttpServletRequest request,
			HttpServletResponse response) {
		memberService.withdraw(user.getMemberId());

		request.getSession().invalidate();
		ResponseCookie cookie = ResponseCookie.from(AuthRestController.SAVE_ID_COOKIE, "")
				.path(AuthRestController.cookiePath(request)).maxAge(0).build();
		response.addHeader(HttpHeaders.SET_COOKIE, cookie.toString());

		request.getSession(true).setAttribute(SessionConst.FLASH, "탈퇴가 완료되었습니다.");
		return "redirect:/";
	}

	@RequestMapping(path = "/logout", method = { RequestMethod.GET, RequestMethod.POST })
	public String logout(HttpServletRequest request) {
		HttpSession session = request.getSession(false);
		if (session != null) session.invalidate();
		return "redirect:/";
	}
}
