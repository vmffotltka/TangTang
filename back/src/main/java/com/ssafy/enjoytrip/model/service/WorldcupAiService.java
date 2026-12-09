package com.ssafy.enjoytrip.model.service;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.openai.OpenAiChatModel.ResponseFormat;
import org.springframework.ai.openai.OpenAiChatOptions;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;
import com.ssafy.enjoytrip.util.JsonUtil;

import lombok.extern.slf4j.Slf4j;

/** 검색 결과를 컨텍스트로 제공하는 RAG. 외부 도구 호출 없이 후보 ID와 취향 해석만 생성합니다. */
@Slf4j
@Service
public class WorldcupAiService {

	private final ObjectProvider<ChatClient> chatClientProvider;
	private final String systemPrompt;

	public WorldcupAiService(ObjectProvider<ChatClient> chatClientProvider, @Value("classpath:prompts/worldcup-system.txt") Resource systemPrompt) throws IOException {
		this.chatClientProvider = chatClientProvider;
		this.systemPrompt = systemPrompt.getContentAsString(StandardCharsets.UTF_8);
	}

	/**
	 * 모델이 고른 후보 ID를 고른 순서대로 돌려줍니다. 검색 결과에 없는 ID와 중복 ID는 버리고 최대 size개까지만 남깁니다.
	 * JSON Schema로는 배열 원소가 서로 달라야 한다는 조건을 강제할 수 없어, 큰 대진에서는 모델이 같은 ID를 반복하기도 합니다.
	 * 그래서 응답 전체를 버리지 않고 쓸 수 있는 ID만 남기며, 부족한 수는 호출하는 쪽에서 검색 순위로 채웁니다.
	 */
	public List<String> select(List<Preference> preferences, List<Candidate> candidates, int size) {
		try {
			var idsSchema = Map.of("type", "array", "minItems", size, "maxItems", size, "items", Map.of("type", "string", "enum", candidates.stream().map(Candidate::contentId).toList()));
			var schema = Map.of("type", "object", "properties", Map.of("ids", idsSchema), "required", List.of("ids"), "additionalProperties", false);
			JsonNode result = call("select", Map.of("size", size, "preferences", preferences, "candidates", candidates.stream().map(this::context).toList()), schema);
			if (result == null || !result.path("ids").isArray()) {
				log.warn("월드컵 AI 후보 응답에 ids 배열이 없습니다.");
				return List.of();
			}
			Set<String> allowed = new HashSet<>(candidates.stream().map(Candidate::contentId).toList());
			Set<String> picked = new LinkedHashSet<>();
			int invented = 0, duplicated = 0;
			for (JsonNode node : result.path("ids")) {
				String id = node.isTextual() ? node.asText() : null;
				if (id == null || !allowed.contains(id)) invented++;
				else if (!picked.add(id)) duplicated++;
			}
			List<String> ids = picked.stream().limit(size).toList();
			if (ids.size() != size || invented > 0 || duplicated > 0) {
				log.warn("월드컵 AI 후보 정리: 요청 {}개, 응답 {}개, 검색 결과에 없는 ID {}개, 중복 {}개 제외 → {}개 사용", size, result.path("ids").size(), invented, duplicated, ids.size());
			}
			return ids;
		} catch (RuntimeException e) {
			log.warn("월드컵 후보 AI 응답을 사용하지 못해 검색 결과로 대체합니다: {}", e.getClass().getSimpleName());
			return List.of();
		}
	}

	public Narrative describe(List<Preference> preferences, List<Match> matches, List<Trait> traits) {
		String champion = matches.getLast().winner().title();
		Narrative fallback = new Narrative("내가 고른 여행 취향", matches.size() + "번 골라서 " + champion + "이(가) 우승했어요. 아래에서 고른 기록과 소개 글 속 근거를 확인해 보세요. 재미로 보는 취향 정리이고 성격 검사는 아니에요.", false);
		try {
			var choices = matches.stream().map(m -> Map.of("roundSize", m.roundSize(), "left", m.left().title(), "right", m.right().title(), "winner", m.winner().title())).toList();
			var schema = Map.of("type", "object", "properties", Map.of("headline", Map.of("type", "string"), "summary", Map.of("type", "string")), "required", List.of("headline", "summary"), "additionalProperties", false);
			JsonNode result = call("report", Map.of("preferences", preferences, "matches", choices, "traits", traits, "winner", context(matches.getLast().winner())), schema);
			if (result == null) return fallback;
			String headline = result.path("headline").asText("").strip();
			String summary = result.path("summary").asText("").strip();
			if (headline.isEmpty() || headline.length() > 50 || summary.isEmpty() || summary.length() > 600) return fallback;
			return new Narrative(headline, summary, true);
		} catch (RuntimeException e) {
			log.warn("월드컵 취향 해석을 생성하지 못해 선택 기록으로 리포트를 만듭니다.");
			return fallback;
		}
	}

	/** 코스 일차의 제목과 한 줄 메모. */
	public record DayLabel(String title, String note) {
	}

	/**
	 * 일차별 장소 이름과 소개만 보고 짧은 제목·메모를 붙입니다. 장소와 순서는 서버가 정한 그대로이며,
	 * 형식이나 길이가 맞지 않으면 빈 목록을 돌려 서버 기본 제목을 쓰게 합니다.
	 */
	public List<DayLabel> labelCourse(List<List<Map<String, String>>> days) {
		try {
			var item = Map.of("type", "object", "properties", Map.of("title", Map.of("type", "string"), "note", Map.of("type", "string")), "required", List.of("title", "note"), "additionalProperties", false);
			var schema = Map.of("type", "object", "properties", Map.of("days", Map.of("type", "array", "minItems", days.size(), "maxItems", days.size(), "items", item)), "required", List.of("days"), "additionalProperties", false);
			JsonNode result = call("course", Map.of("days", days), schema);
			if (result == null || !result.path("days").isArray() || result.path("days").size() != days.size()) return List.of();
			List<DayLabel> labels = new ArrayList<>();
			for (JsonNode node : result.path("days")) {
				String title = node.path("title").asText("").strip();
				String note = node.path("note").asText("").strip();
				if (title.isEmpty() || title.length() > 30 || note.length() > 90) return List.of();
				labels.add(new DayLabel(title, note));
			}
			return List.copyOf(labels);
		} catch (RuntimeException e) {
			log.warn("코스 제목을 생성하지 못해 기본 제목을 씁니다: {}", e.getClass().getSimpleName());
			return List.of();
		}
	}

	private Map<String, Object> context(Candidate candidate) {
		return Map.of("contentId", candidate.contentId(), "title", candidate.title(), "addr", candidate.addr(), "type", candidate.contentType(), "overview", candidate.overview().substring(0, Math.min(candidate.overview().length(), 600)), "tags", candidate.evidence().stream().map(Evidence::label).toList());
	}

	private JsonNode call(String task, Object context, Object schema) {
		ChatClient client = chatClientProvider.getIfAvailable();
		if (client == null) {
			log.warn("월드컵 AI 모델이 비활성화되어 있습니다.");
			return null;
		}
		try {
			ResponseFormat format = ResponseFormat.builder().type(ResponseFormat.Type.JSON_SCHEMA).jsonSchema(JsonUtil.MAPPER.writeValueAsString(schema)).strict(true).build();
			String answer = client.prompt().system(systemPrompt).user("작업: " + task + "\n참고 데이터(JSON):\n" + JsonUtil.MAPPER.writeValueAsString(context))
					.options(OpenAiChatOptions.builder().responseFormat(format)).call().content();
			if (answer == null || answer.length() > 8000) return null;
			String json = answer.strip();
			if (json.startsWith("```")) json = json.replaceFirst("^```(?:json)?\\s*", "").replaceFirst("\\s*```$", "");
			return JsonUtil.parse(json);
		} catch (IOException e) {
			log.warn("월드컵 AI 응답의 JSON을 읽지 못했습니다: {}", e.getClass().getSimpleName());
			return null;
		}
	}
}
