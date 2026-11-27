package com.ssafy.enjoytrip.model.dao;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dto.AttractionDto;

/** AttractionDao (MyBatis 매퍼) - 더미 데이터 기준, 테스트마다 롤백 */
@SpringBootTest
@Transactional
class AttractionDaoTest {

	@Autowired
	AttractionDao attractionDao;

	private static AttractionDto attraction(String id, String sido, String gugun) {
		AttractionDto a = new AttractionDto();
		a.setContentId(id);
		a.setContentTypeId("12");
		a.setTitle("매퍼 테스트 관광지 " + "가".repeat(250)); // 200자로 잘림
		a.setLat(35.16);
		a.setLng(129.16);
		a.setSidoCode(sido);
		a.setGugunCode(gugun);
		return a;
	}

	@Test
	@DisplayName("findByIds: @MapKey 로 contentId → 관광지 Map, 빈 목록이면 빈 Map (in () 오류 없이)")
	void findByIds() {
		Map<String, AttractionDto> map = attractionDao.findByIds(List.of("126078", "126081", "999999999"));
		assertEquals(2, map.size());
		AttractionDto a = map.get("126081");
		assertEquals("해운대해수욕장", a.getTitle());
		assertEquals("12", a.getContentTypeId());
		assertEquals("26", a.getSidoCode());
		assertTrue(a.getLat() > 35 && a.getImage().startsWith("https://")); // first_image → image, latitude → lat
		assertTrue(attractionDao.findByIds(List.of()).isEmpty());
	}

	@Test
	@DisplayName("upsertAll: 새 값에 시도가 없으면 기존 시도·구군 유지, 제목은 컬럼 길이로 자름")
	void upsertKeepsRegion() {
		assertEquals(1, attractionDao.upsertAll(List.of(attraction("900000001", "26", "350"))));
		AttractionDto saved = attractionDao.findById("900000001");
		assertEquals(200, saved.getTitle().length());
		assertEquals("TOUR_API", saved.getSource());

		attractionDao.upsertAll(List.of(attraction("900000001", "", "")));
		saved = attractionDao.findById("900000001");
		assertEquals("26", saved.getSidoCode());
		assertEquals("350", saved.getGugunCode());
	}

	@Test
	@DisplayName("지역 조회 동적 조건 (구군 · 유형 선택), count 와 목록 건수가 같음")
	void byRegion() {
		int count = attractionDao.countByRegion("26", "350", 12);
		List<AttractionDto> list = attractionDao.findByRegion("26", "350", 12, 1000);
		assertEquals(count, list.size());
		assertTrue(list.stream().allMatch(a -> "350".equals(a.getGugunCode()) && "12".equals(a.getContentTypeId())));
		assertTrue(attractionDao.countByRegion("26", "", null) >= count);
	}

	@Test
	@DisplayName("상세 저장: 소개 · 홈페이지 · detail_updated_at, 사진은 지우고 순서대로 다시")
	void detail() {
		AttractionDto d = attraction("126081", "26", "350");
		d.setTitle("해운대해수욕장");
		d.setOverview("소개");
		d.setHomepage("https://example.com");
		assertTrue(attractionDao.upsertDetail(d) > 0);
		attractionDao.deleteImages("126081");
		attractionDao.insertImages("126081", List.of("https://a/1.jpg", "https://a/2.jpg"));

		AttractionDto saved = attractionDao.findById("126081");
		assertEquals("소개", saved.getOverview());
		assertNotNull(saved.getDetailUpdatedAt());
		assertEquals(List.of("https://a/1.jpg", "https://a/2.jpg"), attractionDao.listImages("126081"));
	}

	@Test
	@DisplayName("관리자 등록: 번호 발급(FOR UPDATE) → 저장 → 사각형 검색 · 이름 검색(공백 무시) → 삭제")
	void admin() {
		long next = attractionDao.nextAdminNumber();
		AttractionDto a = attraction("A" + next, "26", "");
		a.setTitle("테스트 관리자 관광지");
		a.setMemberId("admin");
		assertEquals(1, attractionDao.insertAdmin(a));
		assertEquals(next + 1, attractionDao.nextAdminNumber());

		AttractionDto saved = attractionDao.findById("A" + next);
		assertEquals("ADMIN", saved.getSource());
		assertNull(saved.getGugunCode());
		assertTrue(attractionDao.findAdminInBounds(35.1, 35.2, 129.1, 129.2, 12).stream().anyMatch(x -> x.getContentId().equals("A" + next)));
		assertTrue(attractionDao.searchAdmin("테스트관리자").stream().anyMatch(x -> x.getContentId().equals("A" + next)));
		assertEquals(0, attractionDao.countPlanUsage("A" + next));

		assertEquals(1, attractionDao.deleteAdmin("A" + next));
		assertEquals(0, attractionDao.deleteAdmin("126081")); // TourAPI 관광지는 지우지 않음
	}

	@Test
	@DisplayName("수집 기록: 없으면 null / 0, 저장 후 조회")
	void collectLog() {
		assertNull(attractionDao.getCollectedAt("26", "999", 99));
		assertEquals(0, attractionDao.getCollectedTotal("26", "999", 99));
		attractionDao.saveCollectLog("26", "", 99, 1234);
		assertNotNull(attractionDao.getCollectedAt("26", "", 99));
		assertEquals(1234, attractionDao.getCollectedTotal("26", "", 99));
		assertTrue(attractionDao.countPlanUsage("126081") > 0);
	}
}
