package com.ssafy.court.algorithm;

import java.util.Collection;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.PriorityQueue;
import java.util.Set;

/**
 * 알고리즘 #3 - TF-IDF + 코사인 유사도 + 최소 힙 상위 k (유사 판례 검색, F15 · searchPrecedents Tool)
 *
 * <pre>
 * tfidf(t, d) = tf(t, d) · log(N / df(t))
 * cos(q, d)   = Σ q_i·d_i / (‖q‖ · ‖d‖)
 * </pre>
 *
 * 후보 N건, 질의 단어 q개일 때 내적 O(N·q) - 문서 벡터는 희소 맵이라 질의 단어만 조회합니다.
 * 상위 k 선택은 크기 k 의 최소 힙(PriorityQueue)으로 O(N log k).
 */
public final class TfIdf {

	public record Doc(long id, Map<String, Double> weights, double norm) {
	}

	public record Scored(long id, double score) {
	}

	private TfIdf() {
	}

	/** 단어 빈도 (tf = 등장 횟수 / 문서 길이) */
	public static Map<String, Double> termFrequency(List<String> tokens) {
		Map<String, Double> tf = new HashMap<>();
		if (tokens.isEmpty()) return tf;
		for (String t : tokens) tf.merge(t, 1.0, Double::sum);
		double len = tokens.size();
		tf.replaceAll((t, c) -> c / len);
		return tf;
	}

	/** idf(t) = log(N / df(t)) + 1 (스무딩: 모든 문서에 나온 단어도 0 이 되지 않게) */
	public static Map<String, Double> inverseDocumentFrequency(Collection<List<String>> documents) {
		Map<String, Integer> df = new HashMap<>();
		for (List<String> doc : documents) {
			Set<String> unique = new HashSet<>(doc);
			for (String t : unique) df.merge(t, 1, Integer::sum);
		}
		double n = documents.size();
		Map<String, Double> idf = new HashMap<>();
		df.forEach((t, count) -> idf.put(t, Math.log(n / count) + 1));
		return idf;
	}

	public static Map<String, Double> vectorize(List<String> tokens, Map<String, Double> idf, double unknownIdf) {
		Map<String, Double> vector = new LinkedHashMap<>();
		termFrequency(tokens).forEach((t, tf) -> vector.put(t, tf * idf.getOrDefault(t, unknownIdf)));
		return vector;
	}

	public static double norm(Map<String, Double> vector) {
		double sum = 0;
		for (double w : vector.values()) sum += w * w;
		return Math.sqrt(sum);
	}

	/** 질의 벡터의 단어만 돌며 내적 - O(q) */
	public static double cosine(Map<String, Double> query, double queryNorm, Doc doc) {
		if (queryNorm == 0 || doc.norm() == 0) return 0;
		double dot = 0;
		for (Map.Entry<String, Double> e : query.entrySet()) {
			Double w = doc.weights().get(e.getKey());
			if (w != null) dot += e.getValue() * w;
		}
		return dot / (queryNorm * doc.norm());
	}

	/** 상위 k건 (점수 내림차순) - 크기 k 최소 힙, O(N log k) */
	public static List<Scored> topK(Map<String, Double> query, Collection<Doc> docs, int k, double minScore) {
		double qNorm = norm(query);
		PriorityQueue<Scored> heap = new PriorityQueue<>(Comparator.comparingDouble(Scored::score));
		for (Doc doc : docs) {
			double score = cosine(query, qNorm, doc);
			if (score <= minScore) continue;
			if (heap.size() < k) {
				heap.offer(new Scored(doc.id(), score));
			} else if (score > heap.peek().score()) {
				heap.poll();
				heap.offer(new Scored(doc.id(), score));
			}
		}
		return heap.stream().sorted(Comparator.comparingDouble(Scored::score).reversed()).toList();
	}
}
