package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.RETURNS_SELF;
import static org.mockito.Mockito.doAnswer;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.nio.charset.StandardCharsets;
import java.util.Map;
import java.util.concurrent.atomic.AtomicReference;
import java.util.function.Consumer;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.tool.ToolCallback;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.core.io.ByteArrayResource;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.tool.AttractionTool;
import com.ssafy.enjoytrip.tool.WeatherTool;

class AiTripServiceTest {

	private final AttractionService attractionService = mock(AttractionService.class);
	private final WeatherService weatherService = mock(WeatherService.class);
	private final ChatClient client = mock(ChatClient.class);
	private final ObjectProvider<ChatClient> provider = mock(ObjectProvider.class);
	private final AtomicReference<ToolCallback[]> callbacks = new AtomicReference<>();
	private AiTripService service;
	private Consumer<Map<String, ToolCallback>> modelCalls = tools -> { };

	@BeforeEach
	void setUp() throws Exception {
		when(provider.getIfAvailable()).thenReturn(client);
		var prompt = mock(ChatClient.ChatClientRequestSpec.class, RETURNS_SELF);
		var response = mock(ChatClient.CallResponseSpec.class);
		when(client.prompt()).thenReturn(prompt);
		when(prompt.call()).thenReturn(response);
		doAnswer(invocation -> {
			callbacks.set((ToolCallback[]) invocation.getRawArguments()[0]);
			return prompt;
		}).when(prompt).toolCallbacks(any(ToolCallback[].class));
		when(response.content()).thenAnswer(invocation -> {
			ToolCallback[] registered = callbacks.get();
			modelCalls.accept(Map.of(registered[0].getToolDefinition().name(), registered[0], registered[1].getToolDefinition().name(), registered[1]));
			return "조회된 날씨를 고려한 방문 안내";
		});
		service = new AiTripServiceImpl(provider, new AttractionTool(attractionService), new WeatherTool(weatherService), new ByteArrayResource("도구 결과로 안내".getBytes(StandardCharsets.UTF_8)));
		AttractionDto attraction = new AttractionDto();
		attraction.setContentId("126081");
		attraction.setTitle("해운대해수욕장");
		attraction.setLat(35.16);
		attraction.setLng(129.16);
		when(attractionService.getDetail("126081")).thenReturn(attraction);
		when(weatherService.getCurrent(35.16, 129.16)).thenReturn(new WeatherDto.Current(12.7, 89.0, 1.0, 0, 1));
	}

	@Test
	void returnsActualResourcesAndAvoidsDuplicateServiceCalls() {
		modelCalls = tools -> {
			tools.get("getAttraction").call("{\"contentId\":\"126081\"}");
			tools.get("getAttraction").call("{\"contentId\":\"126081\"}");
			tools.get("getCurrentWeather").call("{\"lat\":35.16,\"lng\":129.16}");
		};
		var result = service.guide(new AiTripRequestDto("126081", "방문 참고점"));
		assertEquals("해운대해수욕장", result.resource().attraction().title());
		assertEquals(12.7, result.resource().weather().temp());
		verify(attractionService, times(1)).getDetail("126081");
		verify(weatherService).getCurrent(35.16, 129.16);
	}

	@Test
	void doesNotReuseResourcesAcrossRequests() {
		modelCalls = tools -> {
			tools.get("getAttraction").call("{\"contentId\":\"126081\"}");
			tools.get("getCurrentWeather").call("{\"lat\":35.16,\"lng\":129.16}");
		};
		service.guide(new AiTripRequestDto("126081", null));
		modelCalls = tools -> { };
		assertEquals(502, assertThrows(ServiceException.class, () -> service.guide(new AiTripRequestDto("126081", null))).getStatus());
	}

	@Test
	void rejectsOtherAttractionsAndWeatherWithoutAttraction() {
		modelCalls = tools -> tools.get("getAttraction").call("{\"contentId\":\"999\"}");
		assertEquals(400, assertThrows(ServiceException.class, () -> service.guide(new AiTripRequestDto("126081", null))).getStatus());
		modelCalls = tools -> tools.get("getCurrentWeather").call("{\"lat\":35.16,\"lng\":129.16}");
		assertEquals(400, assertThrows(ServiceException.class, () -> service.guide(new AiTripRequestDto("126081", null))).getStatus());
		verifyNoInteractions(attractionService, weatherService);
	}

	@Test
	void rejectsChangedCoordinates() {
		modelCalls = tools -> {
			tools.get("getAttraction").call("{\"contentId\":\"126081\"}");
			tools.get("getCurrentWeather").call("{\"lat\":37.5,\"lng\":127.0}");
		};
		assertEquals(400, assertThrows(ServiceException.class, () -> service.guide(new AiTripRequestDto("126081", null))).getStatus());
		verifyNoInteractions(weatherService);
	}

	@Test
	void validatesInputBeforeCallingModel() {
		assertEquals(400, assertThrows(ServiceException.class, () -> service.guide(new AiTripRequestDto("bad", null))).getStatus());
		assertEquals(400, assertThrows(ServiceException.class, () -> service.guide(new AiTripRequestDto("126081", "x".repeat(501)))).getStatus());
		verifyNoInteractions(client, attractionService, weatherService);
	}

	@Test
	void reportsDisabledModel() {
		when(provider.getIfAvailable()).thenReturn(null);
		assertEquals(503, assertThrows(ServiceException.class, () -> service.guide(new AiTripRequestDto("126081", null))).getStatus());
	}
}
