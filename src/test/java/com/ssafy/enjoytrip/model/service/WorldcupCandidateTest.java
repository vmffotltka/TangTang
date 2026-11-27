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
		var choices = new java.util.HashMap<String, String>();
		WorldcupPreferences.questions().forEach(q -> choices.put(q.key(), q.right().value()));
		choices.put("transport", "public");
		return choices;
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
	void validatesAllTwelveChoicesAndUsesOnlyActualEvidence() {
		assertEquals(12, WorldcupPreferences.parse(choices()).size());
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
	void keepsOnlyDistinctSearchedIdsFromAiResponse() throws Exception {
		@SuppressWarnings("unchecked")
		ObjectProvider<ChatClient> provider = mock(ObjectProvider.class);
		ChatClient client = mock(ChatClient.class);
		var prompt = mock(ChatClient.ChatClientRequestSpec.class, RETURNS_SELF);
		var response = mock(ChatClient.CallResponseSpec.class);
		when(provider.getIfAvailable()).thenReturn(client);
		when(client.prompt()).thenReturn(prompt);
		when(prompt.call()).thenReturn(response);
		var service = new WorldcupAiService(provider, new ClassPathResource("prompts/worldcup-system.txt"));
		var candidates = IntStream.rangeClosed(1, 40).mapToObj(i -> WorldcupPreferences.candidate(attraction(i))).toList();
		var preferences = WorldcupPreferences.parse(choices());
		String valid = com.ssafy.enjoytrip.util.JsonUtil.MAPPER.writeValueAsString(Map.of("ids", IntStream.rangeClosed(1, 32).mapToObj(String::valueOf).toList()));
		var expected31 = IntStream.rangeClosed(1, 31).mapToObj(String::valueOf).toList();
		// 검색 결과에 없는 ID는 버립니다.
		when(response.content()).thenReturn(valid.replace("\"32\"", "\"99\""));
		assertEquals(expected31, service.select(preferences, candidates, 32));
		// 중복 ID는 한 번만 남깁니다. 부족한 수는 WorldcupCandidateService가 검색 순위로 채웁니다.
		when(response.content()).thenReturn(valid.replace("\"32\"", "\"31\""));
		assertEquals(expected31, service.select(preferences, candidates, 32));
		when(response.content()).thenReturn("{\"ids\":[1, null, \"2\"]}");
		assertEquals(List.of("2"), service.select(preferences, candidates, 32));
		when(response.content()).thenReturn("not json");
		assertTrue(service.select(preferences, candidates, 32).isEmpty());
		when(response.content()).thenReturn("{\"picks\":[\"1\"]}");
		assertTrue(service.select(preferences, candidates, 32).isEmpty());
		when(response.content()).thenReturn("```json\n" + valid + "\n```");
		assertEquals(32, service.select(preferences, candidates, 32).size());
		// 요청한 수보다 많이 오면 앞에서부터 size개만 사용합니다.
		assertEquals(IntStream.rangeClosed(1, 16).mapToObj(String::valueOf).toList(), service.select(preferences, candidates, 16));
		when(provider.getIfAvailable()).thenReturn(null);
		assertTrue(service.select(preferences, candidates, 32).isEmpty());
	}

	@Test
	void retainsMatchingAlternativesAndFallsBackWithoutInventingPlaces() {
		WorldcupDao dao = mock(WorldcupDao.class);
		RegionDao regions = mock(RegionDao.class);
		WorldcupAiService ai = mock(WorldcupAiService.class);
		var service = new WorldcupCandidateService(dao, regions, ai);
		var preferences = WorldcupPreferences.parse(choices());
		when(dao.searchCandidates(eq(""), anyList(), eq(160), eq(false))).thenReturn(IntStream.rangeClosed(1, 40).mapToObj(WorldcupCandidateTest::attraction).toList());
		when(ai.select(anyList(), anyList(), anyInt())).thenReturn(List.of());
		var result = service.find(preferences, "", 32);
		assertEquals(32, result.candidates().size());
		assertEquals(4, result.alternatives().size());
		assertFalse(result.aiUsed());
		assertTrue(result.alternatives().stream().noneMatch(result.candidates()::contains));
		assertThrows(ServiceException.class, () -> service.find(preferences, "99", 32));
		when(dao.searchCandidates(eq(""), anyList(), eq(160), eq(false))).thenReturn(List.of(attraction(1)));
		assertEquals(422, assertThrows(ServiceException.class, () -> service.find(preferences, "", 32)).getStatus());
	}

	@Test
	void fillsMissingAiPicksFromSearchRankWhenAiChoseAtLeastHalf() {
		WorldcupDao dao = mock(WorldcupDao.class);
		WorldcupAiService ai = mock(WorldcupAiService.class);
		var service = new WorldcupCandidateService(dao, mock(RegionDao.class), ai);
		var preferences = WorldcupPreferences.parse(choices());
		when(dao.searchCandidates(eq(""), anyList(), eq(160), eq(false))).thenReturn(IntStream.rangeClosed(1, 80).mapToObj(WorldcupCandidateTest::attraction).toList());

		// 검색 순위 뒤쪽 20곳을 AI가 고름 → 20곳을 그대로 쓰고 12곳은 검색 순위 앞쪽에서 채움
		var aiPicks = IntStream.rangeClosed(41, 60).mapToObj(String::valueOf).toList();
		when(ai.select(anyList(), anyList(), eq(32))).thenReturn(aiPicks);
		var result = service.find(preferences, "", 32);
		var ids = result.candidates().stream().map(c -> c.contentId()).toList();
		assertTrue(result.aiUsed());
		assertEquals(32, ids.stream().distinct().count());
		assertTrue(ids.containsAll(aiPicks));
		assertTrue(ids.containsAll(IntStream.rangeClosed(1, 12).mapToObj(String::valueOf).toList()));
		assertTrue(result.notice().contains("20곳을 골랐고, 나머지 12곳"), result.notice());

		// AI가 절반 미만만 고르면 AI 추천으로 표시하지 않고 검색 순위로만 구성
		when(ai.select(anyList(), anyList(), eq(32))).thenReturn(aiPicks.subList(0, 15));
		result = service.find(preferences, "", 32);
		assertFalse(result.aiUsed());
		assertEquals(IntStream.rangeClosed(1, 32).mapToObj(String::valueOf).sorted().toList(), result.candidates().stream().map(c -> c.contentId()).sorted().toList());
		assertTrue(result.notice().startsWith("AI 추천을 받지 못해"));
	}
}
