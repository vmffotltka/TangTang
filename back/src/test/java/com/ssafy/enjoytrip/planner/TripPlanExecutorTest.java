package com.ssafy.enjoytrip.planner;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyDouble;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.Test;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AiTripResourceDto;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.tool.AttractionTool;
import com.ssafy.enjoytrip.tool.WeatherTool;

class TripPlanExecutorTest {

	private final AttractionTool attractionTool = mock(AttractionTool.class);
	private final WeatherTool weatherTool = mock(WeatherTool.class);
	private final TripPlanExecutor executor = new TripPlanExecutor(attractionTool, weatherTool);
	private final AiTripResourceDto.Attraction haeundae = new AiTripResourceDto.Attraction("126081", "해운대해수욕장", "부산", 35.16, 129.16, "해변");

	@Test
	void chainsAttractionCoordinatesIntoWeather() {
		var weather = new WeatherDto.Current(12.7, 89.0, 1.0, 0, 1);
		when(attractionTool.getAttraction("126081")).thenReturn(haeundae);
		when(weatherTool.getCurrentWeather(35.16, 129.16)).thenReturn(weather);

		var resource = executor.execute(new TripPlan(List.of(TripToolStep.ATTRACTION, TripToolStep.WEATHER), "", false), "126081");

		assertSame(haeundae, resource.attraction());
		assertSame(weather, resource.weather());
		var order = inOrder(attractionTool, weatherTool);
		order.verify(attractionTool).getAttraction("126081");
		order.verify(weatherTool).getCurrentWeather(35.16, 129.16);
	}

	@Test
	void skipsWeatherWhenNotPlanned() {
		when(attractionTool.getAttraction("126081")).thenReturn(haeundae);
		var resource = executor.execute(new TripPlan(List.of(TripToolStep.ATTRACTION), "", false), "126081");
		assertNull(resource.weather());
		verify(weatherTool, never()).getCurrentWeather(anyDouble(), anyDouble());
	}

	@Test
	void keepsServiceErrorsAndWrapsUnexpectedOnes() {
		when(attractionTool.getAttraction("404")).thenThrow(ServiceException.notFound("관광지를 찾을 수 없습니다."));
		assertEquals(404, assertThrows(ServiceException.class, () -> executor.execute(TripPlan.defaultPlan(), "404")).getStatus());

		when(attractionTool.getAttraction("126081")).thenReturn(haeundae);
		when(weatherTool.getCurrentWeather(35.16, 129.16)).thenThrow(new IllegalStateException("timeout"));
		assertEquals(502, assertThrows(ServiceException.class, () -> executor.execute(TripPlan.defaultPlan(), "126081")).getStatus());
	}
}
