package com.ssafy.enjoytrip.model.service;

import java.util.List;

import com.ssafy.enjoytrip.model.dto.PlanDto;

public interface PlanService {

	int MAX_DAYS = 30;
	int MAX_PLACES = 50;

	List<PlanDto> listPlan(String memberId);

	/** 내 여행계획 하나 (없으면 404, 남의 계획이면 403) */
	PlanDto getMyPlan(int planId, String memberId);

	/** 새 계획 저장(id 없음) 또는 내 계획 수정(id 있음). 저장된 계획 반환 */
	PlanDto savePlan(PlanDto plan, String memberId);

	void deletePlan(int planId, String memberId);
}
