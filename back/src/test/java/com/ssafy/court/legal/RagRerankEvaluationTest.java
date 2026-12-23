package com.ssafy.court.legal;

import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.model.ChatModel;
import org.springframework.ai.chat.model.ChatResponse;
import org.springframework.ai.chat.prompt.Prompt;
import org.springframework.ai.openai.OpenAiChatModel;
import org.springframework.ai.openai.OpenAiChatOptions;
import org.springframework.beans.factory.support.StaticListableBeanFactory;
import org.springframework.test.util.ReflectionTestUtils;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.agent.Prompts;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.dao.LogDao;

import static org.mockito.Mockito.*;

/** Explicitly opt in: calls the configured model through the production LegalReranker and AiGateway. */
@EnabledIfEnvironmentVariable(named = "RAG_EVAL_LIVE", matches = "true")
class RagRerankEvaluationTest {
	@Test void evaluateActualReranker() throws Exception {
		String modelName = System.getenv().getOrDefault("AI_RERANK_MODEL", "gpt-4.1");
		var delegate = OpenAiChatModel.builder().options(OpenAiChatOptions.builder()
				.apiKey(System.getenv("SPRING_AI_OPENAI_API_KEY"))
				.baseUrl(System.getenv().getOrDefault("AI_BASE_URL", "https://api.openai.com/v1"))
				.maxRetries(0).timeout(Duration.ofSeconds(60)).model(modelName).temperature(0.0).build()).build();
		List<Map<String, Object>> usage = new ArrayList<>();
		ChatModel measured = new ChatModel() {
			@Override public ChatResponse call(Prompt prompt) {
				ChatResponse response = delegate.call(prompt);
				var u = response.getMetadata().getUsage();
				usage.add(Map.of("inputTokens", u.getPromptTokens(), "outputTokens", u.getCompletionTokens(), "model", response.getMetadata().getModel()));
				return response;
			}
		};
		var beans = new StaticListableBeanFactory();
		beans.addBean("client", ChatClient.create(measured));
		AiGateway ai = new AiGateway(beans.getBeanProvider(ChatClient.class), mock(LogDao.class), 1, 90);
		LegalReranker reranker = new LegalReranker(ai, new Prompts());
		ReflectionTestUtils.setField(reranker, "model", modelName);
		JsonNode input = JsonUtil.tree(Files.readString(Path.of(System.getenv("RAG_EVAL_RETRIEVAL"))));
		Path output = Path.of(System.getenv("RAG_EVAL_RERANK_OUTPUT"));
		List<Map<String, Object>> results = new ArrayList<>();
		for (JsonNode q : input.path("queries")) {
			@SuppressWarnings("unchecked")
			List<Map<String, Object>> candidates = JsonUtil.MAPPER.convertValue(q.path("hybrid").path("top20"), List.class);
			Map<String, Object> row = new LinkedHashMap<>();
			for (String key : List.of("id", "group", "query", "expected", "negative"))
				row.put(key, JsonUtil.MAPPER.convertValue(q.path(key), Object.class));
			for (int limit : List.of(3, 5)) {
				int usageStart = usage.size();
				long start = System.nanoTime();
				var selected = reranker.rerank(null, q.path("query").asText(), candidates, limit);
				row.put("top" + limit, selected.laws().stream().map(law -> law.get("ref")).toList());
				row.put("status" + limit, selected.status());
				row.put("ms" + limit, (System.nanoTime() - start) / 1_000_000.0);
				row.put("usage" + limit, List.copyOf(usage.subList(usageStart, usage.size())));
			}
			results.add(row);
			Files.writeString(output, JsonUtil.write(Map.of("model", modelName, "queries", results)));
			System.out.printf("RERANK %d/%d %s %s %s%n", results.size(), input.path("queries").size(), q.path("id").asText(), row.get("status3"), row.get("status5"));
		}
	}
}
