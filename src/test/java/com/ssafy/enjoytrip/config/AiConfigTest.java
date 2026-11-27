package com.ssafy.enjoytrip.config;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.model.ChatModel;
import org.springframework.ai.model.chat.client.autoconfigure.ChatClientAutoConfiguration;
import org.springframework.ai.model.openai.autoconfigure.OpenAiChatAutoConfiguration;
import org.springframework.ai.model.tool.autoconfigure.ToolCallingAutoConfiguration;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.execution.ToolExecutionException;
import org.springframework.boot.autoconfigure.AutoConfigurations;
import org.springframework.boot.test.context.ConfigDataApplicationContextInitializer;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AttractionDto;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.model.service.AttractionService;
import com.ssafy.enjoytrip.model.service.WeatherService;
import com.ssafy.enjoytrip.tool.AttractionTool;
import com.ssafy.enjoytrip.tool.WeatherTool;
import com.ssafy.enjoytrip.util.JsonUtil;
import com.sun.net.httpserver.HttpServer;

/** 실제 키 없이 로컬 HTTP 서버로 모델 설정과 Tool 왕복 호출을 검증합니다. */
class AiConfigTest {

	private final ApplicationContextRunner contextRunner = new ApplicationContextRunner()
			.withInitializer(new ConfigDataApplicationContextInitializer())
			.withConfiguration(AutoConfigurations.of(ToolCallingAutoConfiguration.class, OpenAiChatAutoConfiguration.class, ChatClientAutoConfiguration.class))
			.withUserConfiguration(AiConfig.class);

	private HttpServer server;
	private final List<JsonNode> requests = new ArrayList<>();
	private final List<String> authorizations = new ArrayList<>();

	@AfterEach
	void stopServer() {
		if (server != null) server.stop(0);
	}

	@Test
	@DisplayName("AI 비활성화 시 API 키 없이 기존 앱 설정을 사용할 수 있음")
	void disabledWithoutKey() {
		contextRunner.withPropertyValues("spring.ai.model.chat=none", "spring.ai.openai.api-key=").run(context -> {
			assertNull(context.getStartupFailure());
			assertTrue(context.getBeansOfType(ChatModel.class).isEmpty());
			assertTrue(context.getBeansOfType(ChatClient.class).isEmpty());
		});
	}

	@Test
	@DisplayName("설정한 접속 주소·모델·인증으로 ChatClient 호출")
	void callsConfiguredModel() throws IOException {
		startServer(false);
		enabledContext().run(context -> {
			assertNull(context.getStartupFailure());
			String answer = context.getBean(ChatClient.class).prompt().user("연결을 확인해줘").call().content();
			assertEquals("ENJOYTRIP_READY", answer);
			assertEquals(1, requests.size());
			assertEquals("test-model", requests.getFirst().path("model").asText());
			assertEquals("Bearer test-key", authorizations.getFirst());
		});
	}

	@Test
	@DisplayName("요청별 Tool 등록 → 실행 → 결과를 모델에 전달 → 최종 응답")
	void callsToolAndReturnsItsResult() throws IOException {
		startServer(true);
		PreparationTool tool = new PreparationTool();
		enabledContext().run(context -> {
			assertNull(context.getStartupFailure());
			String answer = context.getBean(ChatClient.class).prompt().user("준비 상태를 확인해줘").tools(tool).call().content();
			assertEquals("ENJOYTRIP_READY", answer);
			assertTrue(tool.called);
			assertEquals(2, requests.size());
			assertEquals("preparationCheck", requests.getFirst().path("tools").get(0).path("function").path("name").asText());
			JsonNode result = null;
			for (JsonNode message : requests.getLast().path("messages")) {
				if ("tool".equals(message.path("role").asText())) result = message;
			}
			assertNotNull(result);
			assertTrue(result.path("content").asText().contains("ENJOYTRIP_READY"));
			assertFalse(result.path("tool_call_id").asText().isBlank());
		});
	}

	private ApplicationContextRunner enabledContext() {
		return contextRunner.withPropertyValues("spring.ai.model.chat=openai", "spring.ai.openai.api-key=test-key", "spring.ai.openai.base-url=http://127.0.0.1:" + server.getAddress().getPort() + "/custom/v1", "spring.ai.openai.chat.model=test-model", "spring.ai.openai.timeout=5s", "spring.ai.openai.max-retries=0");
	}

	@Test
	@DisplayName("관광지 Tool 결과의 좌표로 날씨 Tool 호출 후 두 결과를 모델에 전달")
	void callsAttractionThenWeather() throws IOException {
		AttractionService attractionService = mock(AttractionService.class);
		WeatherService weatherService = mock(WeatherService.class);
		AttractionDto detail = new AttractionDto();
		detail.setContentId("126081");
		detail.setTitle("해운대해수욕장");
		detail.setLat(35.1590840227);
		detail.setLng(129.1602785648);
		when(attractionService.getDetail("126081")).thenReturn(detail);
		when(weatherService.getCurrent(detail.getLat(), detail.getLng())).thenReturn(new WeatherDto.Current(14.8, 67.0, 1.5, 0, 3));
		startServer(request -> {
			if (requests.size() == 1) return toolCall("getAttraction", Map.of("contentId", "126081"));
			if (requests.size() == 2) {
				JsonNode attraction = toolResult(request, "getAttraction");
				return toolCall("getCurrentWeather", Map.of("lat", attraction.path("lat").asDouble(), "lng", attraction.path("lng").asDouble()));
			}
			return "{\"role\":\"assistant\",\"content\":\"TRIP_READY\"}";
		});
		enabledContext().run(context -> {
			String answer = context.getBean(ChatClient.class).prompt().user("관광지 126081의 현재 날씨를 알려줘")
					.tools(new AttractionTool(attractionService), new WeatherTool(weatherService)).call().content();
			assertEquals("TRIP_READY", answer);
			assertEquals(3, requests.size());
			assertEquals(2, requests.getFirst().path("tools").size());
			assertEquals("해운대해수욕장", toolResult(requests.getLast(), "getAttraction").path("title").asText());
			assertEquals(14.8, toolResult(requests.getLast(), "getCurrentWeather").path("temp").asDouble());
			var order = inOrder(attractionService, weatherService);
			order.verify(attractionService).getDetail("126081");
			order.verify(weatherService).getCurrent(detail.getLat(), detail.getLng());
			order.verifyNoMoreInteractions();
		});
	}

	@Test
	@DisplayName("Tool 오류는 모델에 오류 내용을 보내지 않고 서버로 전달")
	void propagatesToolFailure() throws IOException {
		AttractionService service = mock(AttractionService.class);
		ServiceException failure = ServiceException.notFound("상세 정보를 찾을 수 없습니다.");
		when(service.getDetail("A1")).thenThrow(failure);
		startServer(request -> toolCall("getAttraction", Map.of("contentId", "A1")));
		enabledContext().run(context -> {
			ToolExecutionException error = assertThrows(ToolExecutionException.class, () -> context.getBean(ChatClient.class)
					.prompt().user("관광지 A1을 확인해줘").tools(new AttractionTool(service)).call().content());
			assertSame(failure, error.getCause());
			assertEquals(1, requests.size());
		});
	}

	private static String toolCall(String name, Map<String, ?> arguments) throws IOException {
		return JsonUtil.MAPPER.writeValueAsString(Map.of("role", "assistant", "tool_calls", List.of(Map.of("id", "call-" + name,
				"type", "function", "function", Map.of("name", name, "arguments", JsonUtil.MAPPER.writeValueAsString(arguments))))));
	}

	private static JsonNode toolResult(JsonNode request, String name) throws IOException {
		for (JsonNode message : request.path("messages")) {
			if ("tool".equals(message.path("role").asText()) && ("call-" + name).equals(message.path("tool_call_id").asText())) {
				return JsonUtil.parse(message.path("content").asText());
			}
		}
		throw new IllegalStateException("Tool 결과가 없습니다: " + name);
	}

	private void startServer(boolean callTool) throws IOException {
		startServer(request -> callTool && requests.size() == 1 ? toolCall("preparationCheck", Map.of("text", "READY"))
				: "{\"role\":\"assistant\",\"content\":\"ENJOYTRIP_READY\"}");
	}

	private void startServer(ResponseMessage responseMessage) throws IOException {
		server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
		server.createContext("/custom/v1/chat/completions", exchange -> {
			JsonNode request = JsonUtil.parse(new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
			requests.add(request);
			authorizations.add(exchange.getRequestHeaders().getFirst("Authorization"));
			String message = responseMessage.create(request);
			boolean toolRequest = JsonUtil.parse(message).has("tool_calls");
			String response = "{\"id\":\"chat-test\",\"object\":\"chat.completion\",\"created\":1,\"model\":\"test-model\",\"choices\":[{\"index\":0,\"message\":"
					+ message + ",\"finish_reason\":\"" + (toolRequest ? "tool_calls" : "stop") + "\"}]}";
			byte[] bytes = response.getBytes(StandardCharsets.UTF_8);
			exchange.getResponseHeaders().set("Content-Type", "application/json");
			exchange.sendResponseHeaders(200, bytes.length);
			try (var output = exchange.getResponseBody()) {
				output.write(bytes);
			}
		});
		server.start();
	}

	@FunctionalInterface
	interface ResponseMessage {
		String create(JsonNode request) throws IOException;
	}

	static class PreparationTool {

		boolean called;

		@Tool(description = "준비 상태 확인용 결과를 반환합니다.")
		public String preparationCheck(String text) {
			called = true;
			return "ENJOYTRIP_" + text;
		}
	}
}
