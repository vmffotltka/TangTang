package com.ssafy.enjoytrip.planner;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.charset.StandardCharsets;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.core.io.ByteArrayResource;

class TripPlannerTest {

	private TripPlan plan(StubChatModel model, String question) throws Exception {
		TripPlanner planner = new TripPlanner(new ByteArrayResource("계획만 세우세요".getBytes(StandardCharsets.UTF_8)));
		return planner.plan(ChatClient.create(model), question);
	}

	@Test
	void keepsOnlyAllowedStepsInDependencyOrder() throws Exception {
		var model = new StubChatModel("{\"steps\":[\"weather\",\"ATTRACTION\",\"WEATHER\",\"DELETE_ALL\"],\"reason\":\"날씨를 물었습니다.\"}");
		TripPlan plan = plan(model, "지금 가도 춥지 않을까요?");
		assertEquals(List.of(TripToolStep.ATTRACTION, TripToolStep.WEATHER), plan.steps());
		assertEquals("날씨를 물었습니다.", plan.reason());
		assertFalse(plan.fallback());
		assertTrue(model.prompts.get(0).getUserMessage().getText().contains("지금 가도 춥지 않을까요?"));
	}

	@Test
	void skipsWeatherWhenNotPlannedButAlwaysIncludesAttraction() throws Exception {
		TripPlan plan = plan(new StubChatModel("{\"steps\":[],\"reason\":\"소개만 물었습니다.\"}"), "어떤 곳인가요?");
		assertEquals(List.of(TripToolStep.ATTRACTION), plan.steps());
		assertFalse(plan.includes(TripToolStep.WEATHER));
	}

	@Test
	void fallsBackToFullPlanWhenResponseIsNotJson() throws Exception {
		TripPlan plan = plan(new StubChatModel("관광지와 날씨를 조회하면 됩니다."), "어떤 곳인가요?");
		assertEquals(List.of(TripToolStep.ATTRACTION, TripToolStep.WEATHER), plan.steps());
		assertTrue(plan.fallback());
	}

	@Test
	void fallsBackWhenStepsAreMissing() {
		assertTrue(TripPlanner.normalize(new TripPlanner.Draft(null, "이유")).fallback());
		assertTrue(TripPlanner.normalize(null).fallback());
	}

	@Test
	void truncatesLongReason() {
		TripPlan plan = TripPlanner.normalize(new TripPlanner.Draft(List.of("ATTRACTION"), "가".repeat(500)));
		assertEquals(200, plan.reason().length());
	}
}
