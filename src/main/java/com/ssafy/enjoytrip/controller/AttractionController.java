package com.ssafy.enjoytrip.controller;

import java.util.TreeMap;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.SessionAttribute;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.AttractionService;

import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;

/**
 * 지역별 관광지 화면 (F101 ~ F103) + 관광지 등록 (관리자, F115) - JSP + PRG
 * 지도에 그릴 데이터는 AttractionRestController(/api/attractions) 가 JSON 으로 (TourAPI 인증키는 서버에서만 사용)
 */
@Controller
@RequestMapping("/attraction")
@RequiredArgsConstructor
public class AttractionController {

	private final AttractionService attractionService;

	@GetMapping
	public String attraction(Model model) {
		model.addAttribute("navKey", "attraction");
		return "attraction/attraction";
	}

	@GetMapping("/regist")
	public String registForm(@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user,
			HttpSession session, Model model) {
		if (user == null || !user.isAdmin()) {
			session.setAttribute(SessionConst.FLASH, "관리자만 관광지를 등록할 수 있습니다.");
			return "redirect:/attraction";
		}
		model.addAttribute("navKey", "attraction-regist");
		model.addAttribute("contentTypes", new TreeMap<>(AttractionService.CONTENT_TYPES));
		model.addAttribute("adminAttractions", attractionService.listAdminAttractions());
		return "attraction/regist";
	}

	@PostMapping("/regist")
	public String regist(@RequestParam(required = false) String title, @RequestParam(defaultValue = "") String contentTypeId,
			@RequestParam(defaultValue = "") String sido, @RequestParam(defaultValue = "") String gugun,
			@RequestParam(required = false) String addr, @RequestParam(required = false) String tel,
			@RequestParam(required = false) String image, @RequestParam(required = false) String homepage,
			@RequestParam(required = false) String overview, @RequestParam double lat, @RequestParam double lng,
			@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user, HttpSession session) {
		AttractionDto a = new AttractionDto();
		a.setTitle(title);
		a.setContentTypeId(contentTypeId.trim());
		a.setSidoCode(sido.trim());
		a.setGugunCode(gugun.trim());
		a.setAddr(addr);
		a.setTel(tel);
		a.setImage(image);
		a.setHomepage(homepage);
		a.setOverview(overview);
		a.setLat(lat);
		a.setLng(lng);

		String contentId = attractionService.registAttraction(a, user);
		session.setAttribute(SessionConst.FLASH, "관광지 '" + a.getTitle() + "'을(를) 등록했습니다. (번호 " + contentId + ")");
		return "redirect:/attraction/regist";
	}

	@PostMapping("/delete")
	public String delete(@RequestParam(defaultValue = "") String contentId,
			@SessionAttribute(name = SessionConst.LOGIN_USER, required = false) MemberDto user, HttpSession session) {
		try {
			attractionService.deleteAttraction(contentId.trim(), user);
			session.setAttribute(SessionConst.FLASH, "삭제되었습니다.");
		} catch (ServiceException e) {
			if (e.getStatus() != 409) throw e;
			session.setAttribute(SessionConst.FLASH, e.getMessage()); // 여행계획에 담긴 관광지 (FK) - 등록 화면에서 이유를 알림
		}
		return "redirect:/attraction/regist";
	}
}
