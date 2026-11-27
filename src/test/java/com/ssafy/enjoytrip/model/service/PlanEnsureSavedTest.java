package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.anyMap;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import com.ssafy.enjoytrip.external.TourApiClient;
import com.ssafy.enjoytrip.model.dto.PlanDto;
import com.ssafy.enjoytrip.model.dto.PlanPlaceDto;
import com.ssafy.enjoytrip.util.JsonUtil;

/**
 * 회귀 테스트: 여행계획에 DB 에 없는 관광지를 담아 저장 (PlanService 트랜잭션 안에서 TourAPI 로 받아 REQUIRES_NEW 로 저장 후 재조회)
 * - MyBatis 1차 캐시(findByIds flushCache) 와 REPEATABLE READ 스냅샷(savePlan READ_COMMITTED) 때문에 실패하던 경로
 * - 이 테스트는 실제 트랜잭션 경계를 확인해야 하므로 테스트 트랜잭션(@Transactional)을 쓰지 않고, 끝나면 직접 지웁니다.
 *   (테스트 트랜잭션에 합류하면 savePlan 의 격리 수준 설정이 적용되지 않음)
 * TourAPI 는 @MockitoBean 으로 대신합니다.
 */
@SpringBootTest
class PlanEnsureSavedTest {

	private static final String NEW_ID = "900000777";

	@MockitoBean
	TourApiClient tourApi;

	@Autowired
	PlanService planService;

	@Autowired
	JdbcTemplate jdbc;

	private Integer planId;

	@BeforeEach
	@AfterEach
	void cleanup() {
		if (planId != null) jdbc.update("delete from trip_plan where plan_id = ?", planId); // 여행지는 CASCADE
		jdbc.update("delete from attraction where content_id = ?", NEW_ID); // 사진은 CASCADE
	}

	@Test
	@DisplayName("DB 에 없는 관광지 → TourAPI 상세로 받아 저장(따로 commit) → 같은 트랜잭션에서 다시 찾아 여행계획 저장")
	void savePlanWithAttractionMissingFromDb() throws Exception {
		when(tourApi.request(eq("detailCommon2"), anyMap())).thenReturn(new TourApiClient.Result(List.of(JsonUtil.parse("""
				{ "contentid": "900000777", "contenttypeid": "12", "title": "회귀 테스트 관광지", "addr1": "부산광역시 해운대구",
				  "mapx": "129.1650", "mapy": "35.1600", "lDongRegnCd": "26", "lDongSignguCd": "350",
				  "overview": "소개<br>둘째 줄", "homepage": "<a href=\\"https://example.com\\">홈페이지</a>" }
				""")), 1));
		when(tourApi.request(eq("detailImage2"), anyMap())).thenReturn(new TourApiClient.Result(List.of(), 0));

		PlanDto plan = new PlanDto();
		plan.setTitle("회귀 테스트 계획");
		plan.setStartDate("2026-12-01");
		plan.setEndDate("2026-12-01");
		plan.setPlaces(List.of(place("126081"), place(NEW_ID)));

		PlanDto saved = planService.savePlan(plan, "ssafy");
		planId = saved.getId();

		assertEquals(List.of("126081", NEW_ID), saved.getPlaces().stream().map(PlanPlaceDto::getContentId).toList());
		assertEquals("회귀 테스트 관광지", saved.getPlaces().get(1).getTitle()); // v_trip_plan_place 에서 조인
		assertTrue(saved.getTotalDistance() > 0); // 서버가 DB 좌표로 계산
		assertEquals("소개\n둘째 줄", jdbc.queryForObject("select overview from attraction where content_id = ?", String.class, NEW_ID));
	}

	private static PlanPlaceDto place(String contentId) {
		PlanPlaceDto p = new PlanPlaceDto();
		p.setContentId(contentId);
		return p;
	}
}
