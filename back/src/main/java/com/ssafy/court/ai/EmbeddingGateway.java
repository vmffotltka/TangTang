package com.ssafy.court.ai;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.ai.embedding.EmbeddingModel;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.ssafy.court.dao.LogDao;

import lombok.extern.slf4j.Slf4j;

/**
 * 임베딩 호출 관문 - 법령 근거 검색(RAG)용. spring.ai.model.embedding=openai 일 때만 동작하고,
 * 꺼져 있으면 isAvailable()=false 라 검색은 TF-IDF 키워드만 씁니다 (AI 키가 없어도 서비스는 동작).
 * 호출마다 llm_call_log 에 EMBEDDING 으로 기록하고, 같은 질의는 메모리에 캐시해 다시 부르지 않습니다.
 */
@Slf4j
@Component
public class EmbeddingGateway {

	private static final int BATCH = 64; // 한 요청에 넣는 문장 수
	private static final int CACHE_SIZE = 500;

	private final ObjectProvider<EmbeddingModel> modelProvider;
	private final LogDao logDao;
	private final String modelName;
	private final Map<String, float[]> queryCache = Collections.synchronizedMap(new LinkedHashMap<>(16, 0.75f, true) {
		@Override
		protected boolean removeEldestEntry(Map.Entry<String, float[]> eldest) {
			return size() > CACHE_SIZE;
		}
	});

	public EmbeddingGateway(ObjectProvider<EmbeddingModel> modelProvider, LogDao logDao,
			@Value("${spring.ai.openai.embedding.model:text-embedding-3-small}") String modelName) {
		this.modelProvider = modelProvider;
		this.logDao = logDao;
		this.modelName = modelName;
	}

	public boolean isAvailable() {
		return modelProvider.getIfAvailable() != null;
	}

	public String modelName() {
		return modelName;
	}

	/** 문서 여러 건 - BATCH 개씩 나눠 호출, 실패하면 2번 더 시도 */
	public List<float[]> embedAll(List<String> texts) {
		EmbeddingModel model = require();
		List<float[]> out = new ArrayList<>(texts.size());
		for (int from = 0; from < texts.size(); from += BATCH) {
			List<String> part = texts.subList(from, Math.min(texts.size(), from + BATCH));
			out.addAll(withRetry(() -> model.embed(part)));
		}
		return out;
	}

	/** 검색 질의 1건 - 캐시 */
	public float[] embedQuery(String text) {
		String key = text.strip();
		float[] cached = queryCache.get(key);
		if (cached != null) return cached;
		EmbeddingModel model = require();
		float[] v = withRetry(() -> List.of(model.embed(key))).get(0);
		queryCache.put(key, v);
		return v;
	}

	private List<float[]> withRetry(java.util.function.Supplier<List<float[]>> call) {
		RuntimeException last = null;
		for (int attempt = 1; attempt <= 3; attempt++) {
			long start = System.currentTimeMillis();
			try {
				List<float[]> result = call.get();
				logDao.insertLlmCall("EMBEDDING", null, true, System.currentTimeMillis() - start, null);
				return result;
			} catch (RuntimeException e) {
				last = e;
				String msg = e.toString();
				logDao.insertLlmCall("EMBEDDING", null, false, System.currentTimeMillis() - start, msg.length() > 300 ? msg.substring(0, 300) : msg);
				log.warn("[임베딩] 호출 실패 ({}/3): {}", attempt, msg);
			}
		}
		throw new AiException("임베딩 호출이 3회 모두 실패했습니다.", last);
	}

	private EmbeddingModel require() {
		EmbeddingModel model = modelProvider.getIfAvailable();
		if (model == null) throw new AiException("임베딩 모델이 꺼져 있습니다. (spring.ai.model.embedding=none)");
		return model;
	}
}
