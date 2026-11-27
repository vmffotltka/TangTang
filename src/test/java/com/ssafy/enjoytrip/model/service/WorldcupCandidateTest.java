package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.util.List;
import java.util.Map;
import java.util.stream.IntStream;

import org.junit.jupiter.api.Test;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.core.io.ClassPathResource;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.RegionDao;
import com.ssafy.enjoytrip.model.dao.WorldcupDao;
import com.ssafy.enjoytrip.model.dto.AttractionDto;

class WorldcupCandidateTest {

	static Map<String, String> choices() {
		return Map.of("landscape", "sea", "movement", "walking", "transport", "public", "setting", "nature", "activity", "sightseeing", "pace", "rest");
	}

	static AttractionDto attraction(int id) {
		AttractionDto attraction = new AttractionDto();
		attraction.setContentId(String.valueOf(id));
		attraction.setTitle("해변 " + id);
		attraction.setOverview("<p>바다를 보며 산책하고 공원에서 휴식을 즐겨요.</p>");
		attraction.setContentTypeId("12");
		return attraction;
	}

	@Test
	void validatesAllSixChoicesAndUsesOnlyActualEvidence() {
		assertEquals(6, WorldcupPreferences.parse(choices()).size());
		assertThrows(ServiceException.class, () -> WorldcupPreferences.parse(Map.of("landscape", "sea")));
		var invalid = new java.util.HashMap<>(choices());
		invalid.put("transport", "train");
		assertThrows(ServiceException.class, () -> WorldcupPreferences.parse(invalid));
		var source = attraction(1);
		source.setImage("javascript:alert(1)");
		var candidate = WorldcupPreferences.candidate(source);
		assertEquals("", candidate.image());
		assertFalse(candidate.overview().contains("<p>"));
		assertTrue(candidate.evidence().stream().anyMatch(e -> e.value().equals("sea")));
		assertFalse(candidate.evidence().stream().anyMatch(e -> e.value().equals("public")));
		assertTrue(candidate.evidence().stream().allMatch(e -> (candidate.title() + ". " + candidate.overview()).contains(e.quote())));
	}

	@Test
	void rejectsInventedIdsDuplicatesAndMalformedAiResponses() throws Exception {
		@SuppressWarnings("unchecked")
		ObjectProvider<ChatClient> provider = mock(ObjectProvider.class);
		ChatClient client = mock(ChatClient.class);
		var prompt = mock(ChatClient.ChatClientRequestSpec.class, RETURNS_SELF);
		var response = mock(ChatClient.CallResponseSpec.class);
		when(provider.getIfAvailable()).thenReturn(client);
		when(client.prompt()).thenReturn(prompt);
		when(prompt.call()).thenReturn(response);
		var service = new WorldcupAiService(provider, new ClassPathResource("prompts/worldcup-system.txt"));
		var candidates = IntStream.rangeClosed(1, 10).mapToObj(i -> WorldcupPreferences.candidate(attraction(i))).toList();
		var preferences = WorldcupPreferences.parse(choices());
		when(response.content()).thenReturn("{\"ids\":[\"1\",\"2\",\"3\",\"4\",\"5\",\"6\",\"7\",\"99\"]}");
		assertTrue(service.select(preferences, candidates).isEmpty());
		when(response.content()).thenReturn("{\"ids\":[\"1\",\"2\",\"3\",\"4\",\"5\",\"6\",\"7\",\"7\"]}");
		assertTrue(service.select(preferences, candidates).isEmpty());
		when(response.content()).thenReturn("not json");
		assertTrue(service.select(preferences, candidates).isEmpty());
		when(response.content()).thenReturn("```json\n{\"ids\":[\"1\",\"2\",\"3\",\"4\",\"5\",\"6\",\"7\",\"8\"]}\n```");
		assertEquals(8, service.select(preferences, candidates).size());
		when(provider.getIfAvailable()).thenReturn(null);
		assertTrue(service.select(preferences, candidates).isEmpty());
	}

	@Test
	void retainsMatchingAlternativesAndFallsBackWithoutInventingPlaces() {
		WorldcupDao dao = mock(WorldcupDao.class);
		RegionDao regions = mock(RegionDao.class);
		WorldcupAiService ai = mock(WorldcupAiService.class);
		var service = new WorldcupCandidateService(dao, regions, ai);
		var preferences = WorldcupPreferences.parse(choices());
		when(dao.searchCandidates(eq(""), anyList(), eq(40))).thenReturn(IntStream.rangeClosed(1, 12).mapToObj(WorldcupCandidateTest::attraction).toList());
		when(ai.select(anyList(), anyList())).thenReturn(List.of());
		var result = service.find(preferences, "");
		assertEquals(8, result.candidates().size());
		assertEquals(4, result.alternatives().size());
		assertFalse(result.aiUsed());
		assertTrue(result.alternatives().stream().noneMatch(result.candidates()::contains));
		assertThrows(ServiceException.class, () -> service.find(preferences, "99"));
		when(dao.searchCandidates(eq(""), anyList(), eq(40))).thenReturn(List.of(attraction(1)));
		assertEquals(422, assertThrows(ServiceException.class, () -> service.find(preferences, "")).getStatus());
	}
}
