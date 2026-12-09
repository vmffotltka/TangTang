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
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestAttribute;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.PlanDto;
import com.ssafy.enjoytrip.model.dto.RouteChargerDto;
import com.ssafy.enjoytrip.model.service.ChargerService;
import com.ssafy.enjoytrip.model.service.PlanService;

import lombok.RequiredArgsConstructor;

/**
 * 나의 여행계획 API (F104) - 로그인한 회원의 계획만 (LoginInterceptor: /api/plans/**)
 * 저장 · 수정 응답은 { plan, created } (PlanView.vue 가 쓰는 형식)
 */
@RestController
@RequestMapping("/api/plans")
@RequiredArgsConstructor
public class PlanRestController {

	private final PlanService planService;
	private final ChargerService chargerService;

	@GetMapping
	public List<PlanDto> list(@RequestAttribute(AuthConst.LOGIN_USER) MemberDto user) {
		return planService.listPlan(user.getMemberId());
	}

	@GetMapping("/{id}")
	public PlanDto get(@PathVariable int id, @RequestAttribute(AuthConst.LOGIN_USER) MemberDto user) {
		return planService.getMyPlan(id, user.getMemberId());
	}

	/** 새 계획 → 201 */
	@PostMapping
	public ResponseEntity<Map<String, Object>> create(@RequestBody PlanDto plan,
			@RequestAttribute(AuthConst.LOGIN_USER) MemberDto user) {
		plan.setId(null);
		PlanDto saved = planService.savePlan(plan, user.getMemberId());
		return ResponseEntity.status(HttpStatus.CREATED).body(Map.of("plan", saved, "created", true));
	}

	/** 내 계획 수정 (여행지 목록은 통째로 교체) */
	@PutMapping("/{id}")
	public Map<String, Object> update(@PathVariable int id, @RequestBody PlanDto plan,
			@RequestAttribute(AuthConst.LOGIN_USER) MemberDto user) {
		plan.setId(id);
		return Map.of("plan", planService.savePlan(plan, user.getMemberId()), "created", false);
	}

	@DeleteMapping("/{id}")
	public Map<String, Boolean> delete(@PathVariable int id, @RequestAttribute(AuthConst.LOGIN_USER) MemberDto user) {
		planService.deletePlan(id, user.getMemberId());
		return Map.of("deleted", true);
	}

	/** 여행지 주변 전기차 충전소 (F114 - 관광경로상의 충전소, DB 공간 조회) */
	@GetMapping("/{id}/chargers")
	public List<RouteChargerDto> chargers(@PathVariable int id, @RequestAttribute(AuthConst.LOGIN_USER) MemberDto user) {
		return chargerService.listRouteChargers(id, user.getMemberId());
	}
}
