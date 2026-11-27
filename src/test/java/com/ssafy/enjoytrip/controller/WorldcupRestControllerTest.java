package com.ssafy.enjoytrip.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import java.util.List;
import java.util.stream.IntStream;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import com.ssafy.enjoytrip.config.MvcExceptionHandler;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;
import com.ssafy.enjoytrip.model.service.WorldcupCourseService;
import com.ssafy.enjoytrip.model.service.WorldcupService;
import com.ssafy.enjoytrip.model.service.WorldcupTournament;

class WorldcupRestControllerTest {

	private final WorldcupService service = mock(WorldcupService.class);
	private final WorldcupCourseService courseService = mock(WorldcupCourseService.class);
	private MockMvc mvc;
	private WorldcupTournament tournament;

	@BeforeEach
	void setUp() {
		mvc = MockMvcBuilders.standaloneSetup(new WorldcupRestController(service, courseService)).setControllerAdvice(new MvcExceptionHandler()).build();
		var candidates = IntStream.rangeClosed(1, 16).mapToObj(i -> new Candidate(String.valueOf(i), "관광지 " + i, "서울", "", "관광지", "소개", List.of(), "DB")).toList();
		tournament = new WorldcupTournament(List.of(), new Selection(candidates, List.of(), false, 16, "검색 후보"));
		when(service.start(any())).thenReturn(tournament);
	}

	@Test
	void isolatesSessionAndRejectsTamperedOrExpiredVotes() throws Exception {
		var session = new MockHttpSession();
		mvc.perform(post("/api/worldcup").session(session).contentType(MediaType.APPLICATION_JSON).content("{\"preferences\":{}}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.left.contentId").value("1"));
		String vote = "{\"id\":\"" + tournament.id() + "\",\"matchIndex\":0,\"winnerId\":\"1\"}";
		mvc.perform(post("/api/worldcup/votes").contentType(MediaType.APPLICATION_JSON).content(vote)).andExpect(status().isGone());
		mvc.perform(post("/api/worldcup/votes").session(session).contentType(MediaType.APPLICATION_JSON).content(vote))
				.andExpect(status().isOk()).andExpect(jsonPath("$.completedMatches").value(1));
		mvc.perform(get("/api/worldcup/current").session(session)).andExpect(jsonPath("$.left.contentId").value("3"));
		mvc.perform(post("/api/worldcup/report?id=other").session(session)).andExpect(status().isNotFound());
		mvc.perform(post("/api/worldcup/votes").session(session).contentType(MediaType.APPLICATION_JSON).content("{"))
				.andExpect(status().isBadRequest());
		assertEquals(1, tournament.matches().size());
		verify(service, never()).report(any());

		// 되돌리기는 같은 세션의 같은 월드컵에서만
		mvc.perform(post("/api/worldcup/undo").contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"" + tournament.id() + "\"}")).andExpect(status().isGone());
		mvc.perform(post("/api/worldcup/undo").session(session).contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"other\"}")).andExpect(status().isConflict());
		mvc.perform(post("/api/worldcup/undo").session(session).contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"" + tournament.id() + "\"}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.completedMatches").value(0)).andExpect(jsonPath("$.left.contentId").value("1"));
	}

	@Test
	void returnsCourseFromService() throws Exception {
		var stop = new CourseStop("1", "관광지 1", "서울", "", 37.5, 127.0, 1, true, null, null);
		when(courseService.plan(any())).thenReturn(new Course(1, "car", List.of(new CourseDay(1, "서울 나들이", "", List.of(stop), 0, 0)), 0, false, "안내"));
		mvc.perform(post("/api/worldcup/course").contentType(MediaType.APPLICATION_JSON).content("{\"contentIds\":[\"1\"],\"days\":1,\"transport\":\"car\"}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.plan[0].stops[0].contentId").value("1")).andExpect(jsonPath("$.plan[0].title").value("서울 나들이"));
	}
}
