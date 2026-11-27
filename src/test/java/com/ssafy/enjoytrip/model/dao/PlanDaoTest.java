package com.ssafy.enjoytrip.model.dao;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dto.PlanDto;
import com.ssafy.enjoytrip.model.dto.PlanPlaceDto;

/** PlanDao (MyBatis 매퍼, resultMap + collection) - 더미 데이터 기준, 테스트마다 롤백 */
@SpringBootTest
@Transactional
class PlanDaoTest {

	@Autowired
	PlanDao planDao;

	private static PlanPlaceDto place(String contentId, int day) {
		PlanPlaceDto p = new PlanPlaceDto();
		p.setContentId(contentId);
		p.setDay(day);
		return p;
	}

	private static PlanDto newPlan() {
		PlanDto plan = new PlanDto();
		plan.setWriter("ssafy");
		plan.setTitle("매퍼 테스트 계획");
		plan.setStartDate("2026-12-01");
		plan.setEndDate("2026-12-02");
		plan.setBudget(1000);
		return plan;
	}

	@Test
	@DisplayName("getPlan: 계획 1개 + 여행지 5개를 seq 순서로 묶어서 (뷰에서 관광지 이름·좌표까지)")
	void getPlan() {
		PlanDto plan = planDao.getPlan(1);
		assertEquals("ssafy", plan.getWriter());
		assertEquals("부산 바다 1박 2일", plan.getTitle());
		assertEquals("2026-11-20", plan.getStartDate());
		assertNotNull(plan.getCreatedAt());

		List<PlanPlaceDto> places = plan.getPlaces();
		assertEquals(5, places.size());
		assertEquals(List.of("126081", "2672393", "126078", "2684712", "126658"),
				places.stream().map(PlanPlaceDto::getContentId).toList());
		assertEquals(2, places.get(4).getDay());
		assertNotNull(places.get(0).getTitle());
		assertTrue(places.get(0).getLat() > 30);

		assertNull(planDao.getPlan(999999));
	}

	@Test
	@DisplayName("listPlan: 회원의 계획만, 계획마다 자기 여행지만")
	void listPlan() {
		List<PlanDto> plans = planDao.listPlan("ssafy");
		assertFalse(plans.isEmpty());
		assertTrue(plans.stream().allMatch(p -> "ssafy".equals(p.getWriter())));
		assertTrue(planDao.listPlan("nobody").isEmpty());
	}

	@Test
	@DisplayName("insertPlan + insertPlaces(foreach) → seq 는 목록 순서, 여행지 없는 계획은 빈 목록")
	void insertAndUpdate() {
		PlanDto plan = newPlan();
		assertEquals(1, planDao.insertPlan(plan));
		assertNotNull(plan.getId());
		assertTrue(planDao.getPlan(plan.getId()).getPlaces().isEmpty()); // left join, notNullColumn

		assertEquals(2, planDao.insertPlaces(plan.getId(), List.of(place("126078", 1), place("126081", 2))));
		assertEquals(List.of("126078", "126081"),
				planDao.getPlan(plan.getId()).getPlaces().stream().map(PlanPlaceDto::getContentId).toList());

		plan.setTitle("수정");
		assertEquals(1, planDao.updatePlan(plan));
		assertEquals(2, planDao.deletePlaces(plan.getId()));
		PlanDto saved = planDao.getPlan(plan.getId());
		assertEquals("수정", saved.getTitle());
		assertTrue(saved.getPlaces().isEmpty());
	}

	@Test
	@DisplayName("deletePlan: 여행지도 함께 삭제 (ON DELETE CASCADE)")
	void deletePlan() {
		assertEquals(1, planDao.deletePlan(1));
		assertNull(planDao.getPlan(1));
		assertEquals(0, planDao.deletePlaces(1));
	}
}
