package com.ssafy.enjoytrip.controller;

import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;
import com.ssafy.enjoytrip.model.dto.AiTripResponseDto;
import com.ssafy.enjoytrip.model.service.AiTripService;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/ai/trips")
@RequiredArgsConstructor
public class AiTripRestController {

	private final AiTripService aiTripService;

	@PostMapping
	public AiTripResponseDto guide(@RequestBody AiTripRequestDto request) {
		return aiTripService.guide(request);
	}
}
