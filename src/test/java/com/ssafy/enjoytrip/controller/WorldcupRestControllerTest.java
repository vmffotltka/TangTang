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
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import com.ssafy.enjoytrip.config.MvcExceptionHandler;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;
import com.ssafy.enjoytrip.model.service.WorldcupCourseService;
import com.ssafy.enjoytrip.model.service.WorldcupService;
import com.ssafy.enjoytrip.model.service.WorldcupStore;
import com.ssafy.enjoytrip.model.service.WorldcupTournament;

class WorldcupRestControllerTest {

	private final WorldcupService service = mock(WorldcupService.class);
	private final WorldcupCourseService courseService = mock(WorldcupCourseService.class);
	private MockMvc mvc;
	private WorldcupTournament tournament;

	@BeforeEach
	void setUp() {
		mvc = MockMvcBuilders.standaloneSetup(new WorldcupRestController(service, courseService, new WorldcupStore())).setControllerAdvice(new MvcExceptionHandler()).build();
		var candidates = IntStream.rangeClosed(1, 16).mapToObj(i -> new Candidate(String.valueOf(i), "관광지 " + i, "서울", "", "관광지", "소개", List.of(), "DB")).toList();
		tournament = new WorldcupTournament(List.of(), new Selection(candidates, List.of(), false, 16, "검색 후보"));
		when(service.start(any())).thenReturn(tournament);
	}

	@Test
	void findsTournamentByIdAndRejectsTamperedOrExpiredVotes() throws Exception {
		mvc.perform(post("/api/worldcup").contentType(MediaType.APPLICATION_JSON).content("{\"preferences\":{}}"))
				.andExpect(status().isOk()).andExpect(jsonPath("$.id").value(tournament.id())).andExpect(jsonPath("$.left.contentId").value("1"));
		// 모르는 id (만료 · 다른 사람의 대진을 추측) 는 410
		mvc.perform(post("/api/worldcup/votes").contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"other\",\"matchIndex\":0,\"winnerId\":\"1\"}"))
				.andExpect(status().isGone());
		String vote = "{\"id\":\"" + tournament.id() + "\",\"matchIndex\":0,\"winnerId\":\"1\"}";
		mvc.perform(post("/api/worldcup/votes").contentType(MediaType.APPLICATION_JSON).content(vote))
				.andExpect(status().isOk()).andExpect(jsonPath("$.completedMatches").value(1));
		// 같은 요청을 다시 보내도 다음 경기를 건너뛰지 않음
		mvc.perform(post("/api/worldcup/votes").contentType(MediaType.APPLICATION_JSON).content(vote))
				.andExpect(status().isOk()).andExpect(jsonPath("$.completedMatches").value(1));
		// 화면에 없는 관광지를 고르면 400
		mvc.perform(post("/api/worldcup/votes").contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"" + tournament.id() + "\",\"matchIndex\":1,\"winnerId\":\"9\"}"))
				.andExpect(status().isBadRequest());
		mvc.perform(get("/api/worldcup/current").param("id", tournament.id())).andExpect(jsonPath("$.left.contentId").value("3"));
		mvc.perform(get("/api/worldcup/current").param("id", "other")).andExpect(status().isOk()).andExpect(content().string(""));
		mvc.perform(post("/api/worldcup/report?id=other")).andExpect(status().isGone());
		verify(service, never()).report(any());
		mvc.perform(post("/api/worldcup/votes").contentType(MediaType.APPLICATION_JSON).content("{")).andExpect(status().isBadRequest());
		assertEquals(1, tournament.matches().size());

		// 되돌리기도 id 로
		mvc.perform(post("/api/worldcup/undo").contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"other\"}")).andExpect(status().isGone());
		mvc.perform(post("/api/worldcup/undo").contentType(MediaType.APPLICATION_JSON).content("{\"id\":\"" + tournament.id() + "\"}"))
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
