package com.ssafy.enjoytrip.controller;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

/** 전기자동차 충전소 화면 (F114) - 충전소 목록은 ChargerRestController(/api/chargers) */
@Controller
public class ChargerController {

	@GetMapping("/charger")
	public String charger(Model model) {
		model.addAttribute("navKey", "charger");
		return "charger/charger";
	}
}
