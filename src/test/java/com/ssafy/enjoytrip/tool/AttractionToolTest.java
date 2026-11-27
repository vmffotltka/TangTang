package com.ssafy.enjoytrip.tool;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.ai.support.ToolCallbacks;
import org.springframework.transaction.PlatformTransactionManager;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.TourApiClient;
import com.ssafy.enjoytrip.model.dao.AttractionDao;
import com.ssafy.enjoytrip.model.dao.RegionDao;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.service.AttractionService;
import com.ssafy.enjoytrip.model.service.AttractionServiceImpl;
import com.ssafy.enjoytrip.util.JsonUtil;

class AttractionToolTest {

	@Test
	@DisplayName("Tool 스키마와 JSON 호출: 관광지 요약만 모델에 반환")
	void callsServiceAndReturnsSummary() throws Exception {
		AttractionService service = mock(AttractionService.class);
		AttractionDto detail = new AttractionDto();
		detail.setContentId("126081");
		detail.setTitle("해운대해수욕장");
		detail.setAddr("부산 해운대구");
		detail.setLat(35.1590840227);
		detail.setLng(129.1602785648);
		detail.setOverview("해변 소개");
		detail.setMemberId("internal-member");
		when(service.getDetail("126081")).thenReturn(detail);
		var callback = ToolCallbacks.from(new AttractionTool(service))[0];
		var schema = JsonUtil.parse(callback.getToolDefinition().inputSchema());
		assertTrue(schema.path("required").toString().contains("contentId"));
		assertFalse(schema.path("properties").path("contentId").path("description").asText().isBlank());

		var result = JsonUtil.parse(callback.call("{\"contentId\":\"126081\"}"));
		assertEquals("126081", result.path("contentId").asText());
		assertEquals("해운대해수욕장", result.path("title").asText());
		assertEquals("부산 해운대구", result.path("addr").asText());
		assertEquals(35.1590840227, result.path("lat").asDouble());
		assertEquals(129.1602785648, result.path("lng").asDouble());
		assertEquals("해변 소개", result.path("overview").asText());
		assertEquals(6, result.size());
		assertFalse(result.has("memberId"));
		verify(service).getDetail("126081");
	}

	@Test
	@DisplayName("잘못된 관광지 ID는 기존 Service가 DB·API 호출 전에 거절")
	void rejectsInvalidId() {
		AttractionDao dao = mock(AttractionDao.class);
		RegionDao regionDao = mock(RegionDao.class);
		TourApiClient api = mock(TourApiClient.class);
		var service = new AttractionServiceImpl(dao, regionDao, api, mock(PlatformTransactionManager.class));
		AttractionTool tool = new AttractionTool(service);
		for (String contentId : new String[] {null, "", "해운대", "../126081", "1234567890123456"}) {
			assertEquals(400, assertThrows(ServiceException.class, () -> tool.getAttraction(contentId)).getStatus());
		}
		verifyNoInteractions(dao, regionDao, api);
	}

	@Test
	@DisplayName("조회 실패 시 임의 데이터를 만들지 않고 Service 오류 전달")
	void propagatesServiceFailure() {
		AttractionService service = mock(AttractionService.class);
		ServiceException failure = ServiceException.notFound("상세 정보를 찾을 수 없습니다.");
		when(service.getDetail("A1")).thenThrow(failure);
		assertSame(failure, assertThrows(ServiceException.class, () -> new AttractionTool(service).getAttraction("A1")));
	}
}
