package com.ssafy.enjoytrip.controller;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

import com.ssafy.enjoytrip.model.service.HotplaceService;

/**
 * 핫플 자랑하기 화면 (F105) - 목록·등록·삭제는 HotplaceRestController(/api/hotplaces)
 * 사진(/hotplace/image/**)은 MvcConfigurer 의 리소스 핸들러가 업로드 폴더에서 보여줍니다.
 */
@Controller
public class HotplaceController {

	@GetMapping("/hotplace")
	public String hotplace(Model model) {
		model.addAttribute("navKey", "hotplace");
		model.addAttribute("hotplaceTypes", HotplaceService.TYPES);
		return "hotplace/hotplace";
	}
}
