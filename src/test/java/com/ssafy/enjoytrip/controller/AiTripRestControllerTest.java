package com.ssafy.enjoytrip.controller;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AiTripPlanResponseDto;
import com.ssafy.enjoytrip.model.dto.AiTripResourceDto;
import com.ssafy.enjoytrip.model.dto.AiTripResponseDto;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.model.service.AiTripPlannerService;
import com.ssafy.enjoytrip.model.service.AiTripService;

@SpringBootTest
@AutoConfigureMockMvc
class AiTripRestControllerTest {

	@Autowired
	MockMvc mvc;

	@MockitoBean
	AiTripService service;

	@MockitoBean
	AiTripPlannerService plannerService;

	@Test
	void returnsPlannedAnswerWithExecutedPlan() throws Exception {
		var attraction = new AiTripResourceDto.Attraction("126081", "해운대해수욕장", "부산", 35.16, 129.16, "해변 소개");
		var plan = new AiTripPlanResponseDto.Plan(List.of(new AiTripPlanResponseDto.Step("ATTRACTION", "getAttraction", "관광지 정보 조회")), "소개만 물었습니다.", false);
		when(plannerService.guide(any())).thenReturn(new AiTripPlanResponseDto("방문 안내", plan, new AiTripResourceDto(attraction, null)));
		mvc.perform(post("/api/ai/trips/planned").contentType(MediaType.APPLICATION_JSON).content("{\"contentId\":\"126081\",\"question\":\"어떤 곳인가요?\"}"))
				.andExpect(status().isOk()).andExpect(header().string("Cache-Control", "no-store"))
				.andExpect(jsonPath("$.answer").value("방문 안내"))
				.andExpect(jsonPath("$.plan.steps[0].tool").value("getAttraction"))
				.andExpect(jsonPath("$.plan.steps.length()").value(1))
				.andExpect(jsonPath("$.resource.weather").doesNotExist());
	}

	@Test
	void returnsAnswerAndResources() throws Exception {
		var attraction = new AiTripResourceDto.Attraction("126081", "해운대해수욕장", "부산", 35.16, 129.16, "해변 소개");
		var resource = new AiTripResourceDto(attraction, new WeatherDto.Current(12.7, 89.0, 1.0, 0, 1));
		when(service.guide(any())).thenReturn(new AiTripResponseDto("방문 안내", resource));
		mvc.perform(post("/api/ai/trips").contentType(MediaType.APPLICATION_JSON).content("{\"contentId\":\"126081\"}"))
				.andExpect(status().isOk()).andExpect(header().string("Cache-Control", "no-store"))
				.andExpect(jsonPath("$.answer").value("방문 안내")).andExpect(jsonPath("$.resource.attraction.contentId").value("126081"))
				.andExpect(jsonPath("$.resource.weather.temp").value(12.7));
	}

	@Test
	void returnsReadableErrors() throws Exception {
		when(service.guide(any())).thenThrow(new ServiceException(503, "AI 안내가 아직 준비되지 않았습니다."));
		mvc.perform(post("/api/ai/trips").contentType(MediaType.APPLICATION_JSON).content("{\"contentId\":\"126081\"}"))
				.andExpect(status().isServiceUnavailable()).andExpect(jsonPath("$.message").value("AI 안내가 아직 준비되지 않았습니다."));
		mvc.perform(post("/api/ai/trips").contentType(MediaType.APPLICATION_JSON).content("{"))
				.andExpect(status().isBadRequest());
	}
}
