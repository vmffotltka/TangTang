package com.ssafy.enjoytrip.model.dao;

import static org.junit.jupiter.api.Assertions.*;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

@SpringBootTest
@Transactional
class WorldcupDaoTest {

	@Autowired
	WorldcupDao worldcupDao;

	@Test
	void retrievesStoredPlacesWithRegionalScopeAndBoundedResults() {
		var places = worldcupDao.searchCandidates("26", List.of("바다", "해변", "해수욕장"), 8, false);
		assertEquals(8, places.size());
		assertTrue(places.stream().allMatch(a -> a.getAddr().contains("부산")));
		assertTrue(places.stream().allMatch(a -> List.of("12", "14", "28").contains(a.getContentTypeId())));
		assertTrue(places.stream().anyMatch(a -> a.getTitle().contains("해수욕장")));
		assertTrue(worldcupDao.searchCandidates("99", List.of("바다"), 8, false).isEmpty());
		assertEquals(8, worldcupDao.searchCandidates("", List.of(), 8, true).size());
	}
}
