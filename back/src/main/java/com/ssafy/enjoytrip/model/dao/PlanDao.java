package com.ssafy.enjoytrip.model.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.PlanDto;
import com.ssafy.enjoytrip.model.dto.PlanPlaceDto;

/**
 * trip_plan / trip_plan_place - SQL 은 resources/mappers/plan.xml
 * 계획 + 여행지를 함께 바꾸는 작업의 트랜잭션은 PlanService(@Transactional)가 묶습니다.
 */
@Mapper
public interface PlanDao {

	/** 계획 저장 - 발급된 계획 번호는 plan.id 에 채워짐 */
	int insertPlan(PlanDto plan);

	int updatePlan(PlanDto plan);

	/** 여행지 목록 저장 - 목록 순서대로 seq 1, 2, 3 ... */
	int insertPlaces(@Param("planId") int planId, @Param("places") List<PlanPlaceDto> places);

	int deletePlaces(int planId);

	/** 회원의 계획 (여행지 포함, 최근 수정 순) */
	List<PlanDto> listPlan(String memberId);

	PlanDto getPlan(int planId);

	/** 여행지는 trip_plan_place FK ON DELETE CASCADE 로 함께 삭제 */
	int deletePlan(int planId);
}
