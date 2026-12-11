package com.ssafy.court.algorithm;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.Collection;
import java.util.Comparator;
import java.util.List;
import java.util.PriorityQueue;

/**
 * 알고리즘 #5 - 임베딩(밀집 벡터) 코사인 유사도 + 최소 힙 상위 k (법령 근거 검색, searchLaws Tool)
 *
 * <pre>
 * cos(q, d) = Σ q_i·d_i / (‖q‖ · ‖d‖)        차원 D (text-embedding-3-small: 1536)
 * </pre>
 *
 * 문서 N건 전체와 비교하므로 O(N·D), 상위 k 선택은 TF-IDF 와 같은 크기 k 최소 힙으로 O(N log k).
 * 조문 수백 건 규모에서는 전수 비교가 수 ms 라 별도 벡터 DB(ANN 색인) 없이 메모리에서 계산합니다.
 * 벡터는 DB 에 float32 little-endian 바이트로 저장합니다 (1536차원 = 6KB).
 */
public final class DenseVectors {

	public record Doc(long id, float[] vector, double norm) {
		public static Doc of(long id, float[] vector) {
			return new Doc(id, vector, DenseVectors.norm(vector));
		}
	}

	public record Scored(long id, double score) {
	}

	private DenseVectors() {
	}

	public static double norm(float[] v) {
		double sum = 0;
		for (float x : v) sum += (double) x * x;
		return Math.sqrt(sum);
	}

	public static double cosine(float[] q, double qNorm, Doc d) {
		if (qNorm == 0 || d.norm() == 0 || q.length != d.vector().length) return 0;
		double dot = 0;
		float[] v = d.vector();
		for (int i = 0; i < q.length; i++) dot += (double) q[i] * v[i];
		return dot / (qNorm * d.norm());
	}

	/** 상위 k건 (점수 내림차순) - 크기 k 최소 힙, O(N·D + N log k) */
	public static List<Scored> topK(float[] query, Collection<Doc> docs, int k, double minScore) {
		double qNorm = norm(query);
		PriorityQueue<Scored> heap = new PriorityQueue<>(Comparator.comparingDouble(Scored::score));
		for (Doc d : docs) {
			double score = cosine(query, qNorm, d);
			if (score < minScore) continue;
			if (heap.size() < k) {
				heap.offer(new Scored(d.id(), score));
			} else if (score > heap.peek().score()) {
				heap.poll();
				heap.offer(new Scored(d.id(), score));
			}
		}
		return heap.stream().sorted(Comparator.comparingDouble(Scored::score).reversed()).toList();
	}

	public static byte[] encode(float[] v) {
		ByteBuffer buf = ByteBuffer.allocate(v.length * Float.BYTES).order(ByteOrder.LITTLE_ENDIAN);
		for (float x : v) buf.putFloat(x);
		return buf.array();
	}

	public static float[] decode(byte[] bytes) {
		if (bytes == null || bytes.length % Float.BYTES != 0) return null;
		ByteBuffer buf = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN);
		float[] v = new float[bytes.length / Float.BYTES];
		for (int i = 0; i < v.length; i++) v[i] = buf.getFloat();
		return v;
	}
}
