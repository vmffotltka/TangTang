package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.stream.IntStream;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;

class WorldcupTournamentTest {

	static WorldcupTournament tournament(int size) {
		var candidates = IntStream.rangeClosed(1, size).mapToObj(i -> WorldcupPreferences.candidate(WorldcupCandidateTest.attraction(i))).toList();
		return new WorldcupTournament(WorldcupPreferences.parse(WorldcupCandidateTest.choices()), new Selection(candidates, List.of(), false, size, "검색 결과로 선택"));
	}

	@ParameterizedTest
	@ValueSource(ints = { 16, 32 })
	void completesTournamentWithOneChampionAndCorrectTiedRanks(int size) {
		var tournament = tournament(size);
		assertEquals(409, assertThrows(ServiceException.class, tournament::standings).getStatus());
		for (int i = 0; i < size - 1; i++) {
			State state = tournament.state();
			assertTrue(state.roundSize() >= 2 && state.roundSize() <= size);
			tournament.choose(new VoteRequest(state.id(), i, state.left().contentId()));
		}
		assertEquals("1", tournament.state().winner().contentId());
		assertNull(tournament.state().left());
		assertEquals(List.of(1, 2, 3, 3), tournament.standings().stream().limit(4).map(Standing::rank).toList());
		assertEquals(size == 16 ? 4 : 5, tournament.standings().getFirst().wins());
		assertEquals(size - 1, tournament.matches().size());
		assertEquals(size / 2, tournament.standings().stream().filter(s -> s.rank() == size / 2 + 1).count());
		assertEquals(size - 1, tournament.traits().getFirst().rightVotes());
		assertTrue(tournament.traits().get(2).explanation().contains("확인하지 않았어요"));
	}

	@Test
	void rejectsOtherRunsInvalidCandidatesAndStaleVotesButAllowsExactRetries() {
		var tournament = tournament(16);
		String id = tournament.id();
		assertEquals(409, assertThrows(ServiceException.class, () -> tournament.choose(new VoteRequest("other", 0, "1"))).getStatus());
		assertEquals(400, assertThrows(ServiceException.class, () -> tournament.choose(new VoteRequest(id, 0, "8"))).getStatus());
		assertThrows(ServiceException.class, () -> tournament.choose(new VoteRequest(id, -1, "1")));
		tournament.choose(new VoteRequest(id, 0, "1"));
		tournament.choose(new VoteRequest(id, 0, "1"));
		assertEquals(1, tournament.state().completedMatches());
		assertEquals("3", tournament.state().left().contentId());
		assertEquals(409, assertThrows(ServiceException.class, () -> tournament.choose(new VoteRequest(id, 0, "2"))).getStatus());
		assertEquals(1, tournament.matches().size());
	}

	@Test
	void generatesReportOnceAndKeepsAllCandidatesAndEvidence() {
		var tournament = tournament(32);
		var ai = mock(WorldcupAiService.class);
		when(ai.describe(anyList(), anyList(), anyList())).thenReturn(new Narrative("바다를 좋아하는 여행자", "선택 기록 요약", true));
		var service = new WorldcupServiceImpl(mock(WorldcupCandidateService.class), ai);
		for (int i = 0; i < 31; i++) tournament.choose(new VoteRequest(tournament.id(), i, tournament.state().right().contentId()));
		Report report = service.report(tournament);
		assertSame(report, service.report(tournament));
		assertEquals("32", report.winner().contentId());
		assertEquals(32, report.standings().size());
		assertEquals(12, report.preferences().size());
		assertEquals(31, report.matches().size());
		assertFalse(report.winner().evidence().isEmpty());
		verify(ai, times(1)).describe(anyList(), anyList(), anyList());
	}

	@Test
	void rejectsUnsupportedSizesBeforeRetrieval() {
		var candidates = mock(WorldcupCandidateService.class);
		var service = new WorldcupServiceImpl(candidates, mock(WorldcupAiService.class));
		assertEquals(400, assertThrows(ServiceException.class, () -> service.start(new StartRequest(WorldcupCandidateTest.choices(), "", 8))).getStatus());
		verifyNoInteractions(candidates);
	}
}
