package com.ssafy.enjoytrip.model.service;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.ai.chat.client.ChatClient;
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

	public List<String> select(List<Preference> preferences, List<Candidate> candidates, int size) {
		try {
			JsonNode result = call("select", Map.of("size", size, "preferences", preferences, "candidates", candidates.stream().map(this::context).toList()));
			if (result == null || !result.path("ids").isArray() || result.path("ids").size() != size) return List.of();
			Set<String> allowed = new HashSet<>(candidates.stream().map(Candidate::contentId).toList());
			List<String> ids = JsonUtil.MAPPER.convertValue(result.path("ids"), JsonUtil.MAPPER.getTypeFactory().constructCollectionType(List.class, String.class));
			if (new HashSet<>(ids).size() != size || !allowed.containsAll(ids)) return List.of();
			return List.copyOf(ids);
		} catch (RuntimeException e) {
			log.warn("월드컵 후보 AI 응답을 사용하지 못해 검색 결과로 대체합니다.");
			return List.of();
		}
	}

	public Narrative describe(List<Preference> preferences, List<Match> matches, List<Trait> traits) {
		String champion = matches.getLast().winner().title();
		Narrative fallback = new Narrative("선택으로 완성한 나의 여행 취향", matches.size() + "번의 선택 끝에 " + champion + "이(가) 우승했어요. 아래의 선택 기록과 관광지 소개 속 근거를 함께 살펴보세요. 이번 결과는 여행 취향의 한 단면이며 성격 검사는 아니에요.", false);
		try {
			var choices = matches.stream().map(m -> Map.of("roundSize", m.roundSize(), "left", m.left().title(), "right", m.right().title(), "winner", m.winner().title())).toList();
			JsonNode result = call("report", Map.of("preferences", preferences, "matches", choices, "traits", traits, "winner", context(matches.getLast().winner())));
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

	private Map<String, Object> context(Candidate candidate) {
		return Map.of("contentId", candidate.contentId(), "title", candidate.title(), "addr", candidate.addr(), "type", candidate.contentType(), "overview", candidate.overview().substring(0, Math.min(candidate.overview().length(), 600)), "tags", candidate.evidence().stream().map(Evidence::label).toList());
	}

	private JsonNode call(String task, Object context) {
		ChatClient client = chatClientProvider.getIfAvailable();
		if (client == null) return null;
		try {
			String answer = client.prompt().system(systemPrompt).user("작업: " + task + "\n참고 데이터(JSON):\n" + JsonUtil.MAPPER.writeValueAsString(context)).call().content();
			if (answer == null || answer.length() > 8000) return null;
			String json = answer.strip();
			if (json.startsWith("```")) json = json.replaceFirst("^```(?:json)?\\s*", "").replaceFirst("\\s*```$", "");
			return JsonUtil.parse(json);
		} catch (IOException e) {
			return null;
		}
	}
}
