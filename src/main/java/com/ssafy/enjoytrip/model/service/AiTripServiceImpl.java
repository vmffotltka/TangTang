package com.ssafy.enjoytrip.model.service;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.model.ToolContext;
import org.springframework.ai.support.ToolCallbacks;
import org.springframework.ai.tool.ToolCallback;
import org.springframework.ai.tool.definition.ToolDefinition;
import org.springframework.ai.tool.execution.ToolExecutionException;
import org.springframework.ai.tool.metadata.ToolMetadata;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;
import com.ssafy.enjoytrip.model.dto.AiTripResourceDto;
import com.ssafy.enjoytrip.model.dto.AiTripResponseDto;
import com.ssafy.enjoytrip.model.dto.WeatherDto;
import com.ssafy.enjoytrip.tool.AttractionTool;
import com.ssafy.enjoytrip.tool.WeatherTool;
import com.ssafy.enjoytrip.util.JsonUtil;

/** 모델이 선택한 Tool을 실행하고, 실제 실행 결과를 요청별로 모아 반환합니다. */
@Service
public class AiTripServiceImpl implements AiTripService {

	private final ObjectProvider<ChatClient> chatClientProvider;
	private final AttractionTool attractionTool;
	private final WeatherTool weatherTool;
	private final String systemPrompt;

	public AiTripServiceImpl(ObjectProvider<ChatClient> chatClientProvider, AttractionTool attractionTool, WeatherTool weatherTool, @Value("classpath:prompts/trip-system.txt") Resource systemPrompt) throws IOException {
		this.chatClientProvider = chatClientProvider;
		this.attractionTool = attractionTool;
		this.weatherTool = weatherTool;
		this.systemPrompt = systemPrompt.getContentAsString(StandardCharsets.UTF_8);
	}

	@Override
	public AiTripResponseDto guide(AiTripRequestDto request) {
		if (request == null || request.contentId() == null || !request.contentId().matches("^A?\\d{1,15}$")) {
			throw ServiceException.badRequest("관광지 번호가 올바르지 않습니다.");
		}
		String question = request.question() == null || request.question().isBlank() ? "조회된 날씨를 고려해 방문 시 참고점을 알려주세요." : request.question().trim();
		if (question.length() > 500) throw ServiceException.badRequest("질문은 500자 이하로 입력하세요.");
		ChatClient client = chatClientProvider.getIfAvailable();
		if (client == null) throw new ServiceException(503, "AI 안내가 아직 준비되지 않았습니다. 잠시 후 다시 이용해주세요.");

		TripTools tools = new TripTools(request.contentId());
		try {
			ToolCallback[] callbacks = ToolCallbacks.from(attractionTool, weatherTool);
			for (int i = 0; i < callbacks.length; i++) callbacks[i] = tools.capture(callbacks[i]);
			String answer = client.prompt().system(systemPrompt + "\n서버가 지정한 관광지 ID: " + request.contentId())
					.user(question).toolCallbacks(callbacks).call().content();
			if (answer == null || answer.isBlank() || tools.attraction == null || tools.weather == null) {
				throw new ServiceException(502, "관광지와 날씨를 확인한 안내를 생성하지 못했습니다. 다시 시도해주세요.");
			}
			return new AiTripResponseDto(answer.strip(), new AiTripResourceDto(tools.attraction, tools.weather));
		} catch (ToolExecutionException e) {
			if (e.getCause() instanceof ServiceException serviceException) throw serviceException;
			throw new ServiceException(502, "관광지 또는 날씨 정보를 불러오지 못했습니다. 잠시 후 다시 시도해주세요.");
		} catch (ServiceException e) {
			throw e;
		} catch (RuntimeException e) {
			throw new ServiceException(502, "AI 응답을 받지 못했습니다. 잠시 후 다시 시도해주세요.");
		}
	}

	/** 싱글턴 Service의 필드에 결과를 보관하지 않고 요청마다 새로 만듭니다. */
	private static class TripTools {

		private final String contentId;
		private final Map<String, String> results = new HashMap<>();
		private AiTripResourceDto.Attraction attraction;
		private WeatherDto.Current weather;

		TripTools(String contentId) {
			this.contentId = contentId;
		}

		ToolCallback capture(ToolCallback delegate) {
			return new ToolCallback() {
				@Override
				public ToolDefinition getToolDefinition() {
					return delegate.getToolDefinition();
				}

				@Override
				public ToolMetadata getToolMetadata() {
					return delegate.getToolMetadata();
				}

				@Override
				public String call(String input) {
					return call(input, null);
				}

				@Override
				public String call(String input, ToolContext context) {
					return execute(delegate, input, context);
				}
			};
		}

		private synchronized String execute(ToolCallback delegate, String input, ToolContext context) {
			String name = delegate.getToolDefinition().name();
			try {
				var args = JsonUtil.parse(input);
				if ("getAttraction".equals(name)) {
					if (!contentId.equals(args.path("contentId").asText())) throw ServiceException.badRequest("선택한 관광지만 조회할 수 있습니다.");
				} else if ("getCurrentWeather".equals(name)) {
					if (attraction == null) throw ServiceException.badRequest("관광지를 먼저 조회해야 합니다.");
					if (Double.compare(args.path("lat").asDouble(Double.NaN), attraction.lat()) != 0 || Double.compare(args.path("lng").asDouble(Double.NaN), attraction.lng()) != 0) {
						throw ServiceException.badRequest("조회된 관광지의 좌표로 날씨를 확인해야 합니다.");
					}
				} else {
					throw ServiceException.badRequest("지원하지 않는 조회입니다.");
				}
				if (results.containsKey(name)) return results.get(name);
				String result = delegate.call(input, context);
				if ("getAttraction".equals(name)) attraction = JsonUtil.MAPPER.readValue(result, AiTripResourceDto.Attraction.class);
				else weather = JsonUtil.MAPPER.readValue(result, WeatherDto.Current.class);
				results.put(name, result);
				return result;
			} catch (IOException e) {
				throw new ServiceException(502, "조회 결과를 읽지 못했습니다. 다시 시도해주세요.");
			}
		}
	}
}
