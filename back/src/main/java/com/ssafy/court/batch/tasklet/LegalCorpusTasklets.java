package com.ssafy.court.batch.tasklet;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Path;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.ai.EmbeddingGateway;
import com.ssafy.court.algorithm.DenseVectors;
import com.ssafy.court.batch.ai.LawGlossWriter;
import com.ssafy.court.batch.pdf.DatasetExporter;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.dao.LegalDocDao;
import com.ssafy.court.domain.LegalDoc;
import com.ssafy.court.external.LawApiClient;
import com.ssafy.court.legal.LawChunker;
import com.ssafy.court.legal.LegalSearchService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 법령 근거 자료 Job (RAG 의 색인 단계) - legal/corpus.json 의 조문을 국가법령정보 API 에서 받아 임베딩합니다.
 * 1) collectLawStep  법령마다 현행 본문을 받아 조문(긴 조문은 항 · 호)으로 나눠 legal_doc 에 upsert
 * 2) describeLawStep AI 가 조문마다 일상 상황 설명을 씀 (일상어 질의 ↔ 법령 용어를 잇는 검색 확장)
 * 3) embedLawStep    임베딩이 없거나 본문 · 상황 설명이 바뀐 덩어리만 임베딩 (재실행해도 같은 조문은 다시 부르지 않음)
 * 4) exportLawStep  데이터셋 CSV 로 내보내고 메모리 검색 색인을 다시 불러옴
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class LegalCorpusTasklets {

	private final LawApiClient lawApi;
	private final LegalDocDao dao;
	private final EmbeddingGateway embeddings;
	private final LegalSearchService search;
	private final DatasetExporter exporter;
	private final StepSupport support;
	private final LawGlossWriter glossWriter;

	private static final int GLOSS_BATCH = 10;

	public Tasklet collect() {
		return (contribution, ctx) -> {
			if (!lawApi.isConfigured()) {
				log.warn("[법령 수집] law.oc 가 없어 건너뜁니다.");
				return RepeatStatus.FINISHED;
			}
			JsonNode corpus = readCorpus();
			int laws = 0;
			int docs = 0;
			for (JsonNode law : corpus.path("laws")) {
				String name = law.path("name").asText();
				laws++;
				try {
					LawApiClient.LawInfo info = lawApi.findLaw(name);
					List<String> wanted = new ArrayList<>();
					law.path("articles").forEach(a -> wanted.add(a.asText()));
					int found = 0;
					List<String> keys = new ArrayList<>();
					for (JsonNode article : lawApi.articles(info.mst())) {
						if (!wanted.isEmpty() && !wanted.contains(articleNo(article))) continue;
						found++;
						for (LegalDoc d : LawChunker.chunk(info.lawId(), name, article)) {
							dao.upsert(d);
							keys.add(d.getSourceKey());
							docs++;
						}
					}
					if (!keys.isEmpty()) {
						int removed = dao.deleteStale(name, keys);
						if (removed > 0) log.info("[법령 수집] {} - 이번 수집에 없는 덩어리 {}건 정리", name, removed);
					}
					if (!wanted.isEmpty() && found < wanted.size()) {
						log.warn("[법령 수집] {} - 목록 {}개 중 {}개만 찾음 (조문 번호가 바뀌었을 수 있음)", name, wanted.size(), found);
					}
				} catch (RuntimeException e) {
					support.skip(ctx, name, e);
				}
			}
			StepSupport.step(ctx).setReadCount(laws);
			contribution.incrementWriteCount(docs);
			StepSupport.put(ctx, BatchKeys.LEGAL_DOCS, docs);
			log.info("[법령 수집] 법령 {}개 → 덩어리 {}건 저장", laws, docs);
			return RepeatStatus.FINISHED;
		};
	}

	/** AI 가 조문마다 일상 상황 설명을 씁니다 (10개씩 한 번에). AI 가 꺼져 있으면 건너뛰고 법령 본문만으로 색인합니다. */
	public Tasklet describe() {
		return (contribution, ctx) -> {
			if (!glossWriter.isAiAvailable()) {
				log.warn("[법령 상황 설명] AI 가 꺼져 있어 건너뜁니다 - 법령 본문만으로 색인합니다.");
				return RepeatStatus.FINISHED;
			}
			List<LegalDoc> targets = dao.findNeedingGloss();
			StepSupport.step(ctx).setReadCount(targets.size());
			int written = 0;
			for (int from = 0; from < targets.size(); from += GLOSS_BATCH) {
				List<LegalDoc> part = targets.subList(from, Math.min(targets.size(), from + GLOSS_BATCH));
				Map<Long, String> got = new HashMap<>();
				try {
					got.putAll(glossWriter.describe(part));
				} catch (RuntimeException e) {
					log.info("[법령 상황 설명] {}건 묶음 실패 - 한 건씩 다시 시도: {}", part.size(), e.getMessage());
				}
				// 묶음 응답에서 빠진 조문은 한 건씩 다시 (긴 묶음에서 모델이 몇 개를 건너뛰는 경우가 있음)
				for (LegalDoc d : part) {
					if (got.containsKey(d.getDocId())) continue;
					try {
						got.putAll(glossWriter.describe(List.of(d)));
					} catch (RuntimeException e) {
						support.skip(ctx, d.getRef(), e);
					}
				}
				for (var e : got.entrySet()) {
					dao.updateGloss(e.getKey(), e.getValue());
					written++;
				}
			}
			contribution.incrementWriteCount(written);
			StepSupport.put(ctx, BatchKeys.LEGAL_GLOSSED, written);
			log.info("[법령 상황 설명] {}건 중 {}건 작성", targets.size(), written);
			return RepeatStatus.FINISHED;
		};
	}

	public Tasklet embed() {
		return (contribution, ctx) -> {
			if (!embeddings.isAvailable()) {
				log.warn("[법령 임베딩] 임베딩 모델이 꺼져 있어 건너뜁니다 - 검색은 TF-IDF 키워드만 씁니다.");
				return RepeatStatus.FINISHED;
			}
			List<LegalDoc> targets = dao.findNeedingEmbedding(embeddings.modelName());
			StepSupport.step(ctx).setReadCount(targets.size());
			if (targets.isEmpty()) return RepeatStatus.FINISHED;
			// 인용 표기 · 제목 · 본문 · AI 상황 설명을 함께 임베딩 (키워드 색인과 같은 글)
			List<String> texts = targets.stream().map(LegalSearchService::indexText).toList();
			List<float[]> vectors = embeddings.embedAll(texts);
			for (int i = 0; i < targets.size(); i++) {
				dao.updateEmbedding(targets.get(i).getDocId(), DenseVectors.encode(vectors.get(i)), embeddings.modelName());
			}
			contribution.incrementWriteCount(targets.size());
			StepSupport.put(ctx, BatchKeys.LEGAL_EMBEDDED, targets.size());
			log.info("[법령 임베딩] {}건 ({}, {}차원)", targets.size(), embeddings.modelName(), vectors.isEmpty() ? 0 : vectors.get(0).length);
			return RepeatStatus.FINISHED;
		};
	}

	public Tasklet export() {
		return (contribution, ctx) -> {
			List<LegalDoc> rows = dao.findAll();
			LocalDate runDate = StepSupport.dateParam(ctx, BatchKeys.RUN_DATE);
			Path file = exporter.exportLegal(runDate, rows);
			contribution.incrementWriteCount(rows.size());
			StepSupport.put(ctx, BatchKeys.LEGAL_FILE, file.getFileName().toString());
			search.reload();
			return RepeatStatus.FINISHED;
		};
	}

	private static String articleNo(JsonNode article) {
		String branch = article.path("조문가지번호").asText("");
		return article.path("조문번호").asText() + (branch.isBlank() ? "" : "의" + branch);
	}

	private static JsonNode readCorpus() throws IOException {
		try (InputStream in = new ClassPathResource("legal/corpus.json").getInputStream()) {
			return JsonUtil.MAPPER.readTree(in);
		}
	}
}
