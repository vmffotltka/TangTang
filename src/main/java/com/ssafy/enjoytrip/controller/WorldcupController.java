package com.ssafy.enjoytrip.controller;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

@Controller
public class WorldcupController {

	@GetMapping({ "/worldcup", "/worldcup/report" })
	public String worldcup(Model model) {
		model.addAttribute("navKey", "worldcup");
		return "worldcup/worldcup";
	}
}
