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

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.WeatherApiClient;
import com.ssafy.enjoytrip.model.dao.WeatherDao;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.model.service.WeatherService;
import com.ssafy.enjoytrip.model.service.WeatherServiceImpl;
import com.ssafy.enjoytrip.util.JsonUtil;

class WeatherToolTest {

	@Test
	@DisplayName("Tool JSON 좌표 전달과 날씨 결과 직렬화, 미확인 값은 null 유지")
	void callsServiceWithCoordinates() throws Exception {
		WeatherService service = mock(WeatherService.class);
		when(service.getCurrent(35.1590840227, 129.1602785648)).thenReturn(new WeatherDto.Current(14.8, 67.0, 1.5, 0, null));
		var callback = ToolCallbacks.from(new WeatherTool(service))[0];
		var schema = JsonUtil.parse(callback.getToolDefinition().inputSchema());
		for (String field : new String[] {"lat", "lng"}) {
			assertTrue(schema.path("required").toString().contains(field));
			assertFalse(schema.path("properties").path(field).path("description").asText().isBlank());
		}
		var result = JsonUtil.parse(callback.call("{\"lat\":35.1590840227,\"lng\":129.1602785648}"));
		assertEquals(14.8, result.path("temp").asDouble());
		assertEquals(67.0, result.path("humidity").asDouble());
		assertEquals(1.5, result.path("wind").asDouble());
		assertEquals(0, result.path("pty").asInt());
		assertTrue(result.path("sky").isNull());
		verify(service).getCurrent(35.1590840227, 129.1602785648);
	}

	@Test
	@DisplayName("뒤바뀐 좌표·국외 좌표·비정상 수치는 DB·API 호출 전에 거절")
	void rejectsInvalidCoordinates() {
		WeatherDao dao = mock(WeatherDao.class);
		WeatherApiClient api = mock(WeatherApiClient.class);
		WeatherTool tool = new WeatherTool(new WeatherServiceImpl(dao, api));
		for (double[] point : new double[][] {{129.16, 35.16}, {0, 0}, {Double.NaN, 129}, {35, Double.POSITIVE_INFINITY}}) {
			assertEquals(400, assertThrows(ServiceException.class, () -> tool.getCurrentWeather(point[0], point[1])).getStatus());
		}
		verifyNoInteractions(dao, api);
	}

	@Test
	@DisplayName("날씨 조회 실패 시 Service 오류 전달")
	void propagatesServiceFailure() {
		WeatherService service = mock(WeatherService.class);
		ServiceException failure = new ServiceException(502, "기상청 조회에 실패했습니다.");
		when(service.getCurrent(35.16, 129.16)).thenThrow(failure);
		assertSame(failure, assertThrows(ServiceException.class, () -> new WeatherTool(service).getCurrentWeather(35.16, 129.16)));
	}
}
