package com.ssafy.court.legal;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

import org.junit.jupiter.api.Test;

import com.ssafy.court.ai.EmbeddingGateway;
import com.ssafy.court.dao.LegalDocDao;

class LegalArchiveTest {

	@Test
	void archiveLoadsWithoutDatabaseOrEmbeddings() {
		var service = new LegalSearchService(mock(LegalDocDao.class), mock(EmbeddingGateway.class), 0.3, 0.05, 60);
		service.loadOnStartup();
		assertEquals(14163, service.status().get("documents"));
		assertEquals(160, service.lawNames().size());
		var result = service.search("친구가 술자리에서 들은 창업 아이디어를 가로챘어요", 3, LegalSearchService.Mode.HYBRID, true);
		var doc = result.hits().get(0).doc();
		assertEquals(LegalArchive.IDEA_URL, doc.getUrl());
		assertTrue(doc.getContent().contains("제1호 차목"));
		assertEquals(LegalArchive.IDEA_URL, service.mentionedIn("부정경쟁방지법 제2조 제1호 차목").get(0).get("url"));
		assertEquals(LegalArchive.IDEA_URL, service.ideaEvidence("창업 아이디어 도용").get(0).get("url"));
		assertTrue(service.ideaEvidence("친구와 다툼").isEmpty());
		assertEquals("민법 제750조", service.search("민법 제750조", 3, LegalSearchService.Mode.SPARSE).hits().get(0).doc().getRef());
		assertFalse(service.search("층간소음", 3, LegalSearchService.Mode.HYBRID).hits().isEmpty());
		assertTrue(service.search("오늘 점심 뭐 먹을까", 3, LegalSearchService.Mode.HYBRID, true).hits().isEmpty());
		assertEquals("CURATED", service.search("선물을 중고로 팔았다", 3, LegalSearchService.Mode.HYBRID).mode());
	}
}
