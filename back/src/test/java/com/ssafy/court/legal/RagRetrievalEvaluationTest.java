package com.ssafy.court.legal;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.ai.EmbeddingGateway;
import com.ssafy.court.algorithm.DenseVectors;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.dao.LegalDocDao;
import com.ssafy.court.domain.LegalDoc;

/** Opt-in, no API calls: the same test runs against the baseline and modified production code. */
@EnabledIfEnvironmentVariable(named = "RAG_EVAL_INPUT", matches = ".+")
class RagRetrievalEvaluationTest {
	@Test void evaluateFrozenCorpus() throws Exception {
		JsonNode input = JsonUtil.tree(Files.readString(Path.of(System.getenv("RAG_EVAL_INPUT"))));
		String model = input.path("metadata").path("embeddingModel").asText();
		boolean embeddingEnabled = input.path("metadata").path("embeddingEnabled").asBoolean();
		List<LegalDoc> docs = new ArrayList<>();
		for (JsonNode d : input.path("documents")) {
			String ref = d.path("ref").asText();
			docs.add(LegalDoc.builder().docId(d.path("doc_id").asLong()).sourceKey(LegalCitations.keyOfRef(ref))
					.lawName(d.path("law_name").asText()).ref(ref).title(d.path("title").asText())
					.content(d.path("content").asText()).gloss(d.path("ai_gloss").asText()).url(d.path("url").asText())
					.effectiveDate(d.path("effective_date").asText()).embeddingModel(model)
					.embedding(embeddingEnabled ? DenseVectors.encode(vector(d.path("vector"))) : null).build());
		}
		Map<String, float[]> vectors = new LinkedHashMap<>();
		for (JsonNode q : input.path("queries")) vectors.put(q.path("query").asText(), vector(q.path("vector")));
		EmbeddingGateway embeddings = mock(EmbeddingGateway.class);
		when(embeddings.modelName()).thenReturn(model);
		when(embeddings.isAvailable()).thenReturn(embeddingEnabled);
		when(embeddings.embedQuery(anyString())).thenAnswer(call -> vectors.get(call.getArgument(0)));
		LegalDocDao dao = mock(LegalDocDao.class);
		when(dao.findAll()).thenReturn(docs);
		LegalSearchService service = new LegalSearchService(dao, embeddings, 0.20, 0.02, 60, 0.03);
		service.loadOnStartup();
		for (int warmup = 0; warmup < 2; warmup++) for (String q : vectors.keySet()) service.search(q, 20, LegalSearchService.Mode.HYBRID);
		List<Map<String, Object>> results = new ArrayList<>();
		for (JsonNode q : input.path("queries")) {
			Map<String, Object> row = new LinkedHashMap<>();
			for (String key : List.of("id", "group", "query", "expected", "negative"))
				row.put(key, JsonUtil.MAPPER.convertValue(q.path(key), Object.class));
			for (LegalSearchService.Mode mode : List.of(LegalSearchService.Mode.HYBRID, LegalSearchService.Mode.SPARSE)) {
				Map<String, Object> measured = new LinkedHashMap<>();
				for (int k : List.of(3, 5, 20)) {
					List<Double> times = new ArrayList<>();
					LegalSearchService.Result found = null;
					for (int repeat = 0; repeat < 12; repeat++) {
						long start = System.nanoTime();
						found = service.search(q.path("query").asText(), k, mode);
						times.add((System.nanoTime() - start) / 1_000_000.0);
					}
					measured.put("top" + k, found.hits().stream().map(hit -> LegalSearchService.view(hit, 2400)).toList());
					measured.put("ms" + k, times);
				}
				row.put(mode.name().toLowerCase(), measured);
			}
			results.add(row);
		}
		Map<String, Object> report = new LinkedHashMap<>();
		report.put("metadata", JsonUtil.MAPPER.convertValue(input.path("metadata"), Object.class));
		report.put("status", service.status());
		report.put("timingNote", embeddingEnabled
				? "Warm in-memory retrieval, frozen query embeddings, 12 repetitions. Excludes query embedding network time."
				: "Offline TF-IDF + archive retrieval; HYBRID falls back to SPARSE. Warm in-memory, 12 repetitions, no external API calls.");
		report.put("queries", results);
		Path output = Path.of(System.getenv("RAG_EVAL_OUTPUT"));
		Files.createDirectories(output.toAbsolutePath().getParent());
		Files.writeString(output, JsonUtil.write(report));
		System.out.println("RAG retrieval evaluation: " + results.size() + " queries -> " + output);
	}

	private static float[] vector(JsonNode values) {
		float[] result = new float[values.size()];
		for (int i = 0; i < result.length; i++) result[i] = (float) values.get(i).asDouble();
		return result;
	}
}
