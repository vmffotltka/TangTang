package com.ssafy.enjoytrip.controller;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

/** 나의 여행계획 화면 (F104) - 계획 저장·목록·삭제는 PlanRestController(/api/plans) */
@Controller
public class PlanController {

	@GetMapping("/plan")
	public String plan(Model model) {
		model.addAttribute("navKey", "plan");
		return "plan/plan";
	}
}
