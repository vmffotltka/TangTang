package com.ssafy.court.algorithm;

import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 알고리즘 #6 - Reciprocal Rank Fusion (하이브리드 검색 결합)
 *
 * <pre>
 * RRF(d) = Σ_r 1 / (k + rank_r(d))        rank 는 1부터, k = 60 (Cormack et al., 2009)
 * </pre>
 *
 * 키워드 검색(TF-IDF 코사인)과 의미 검색(임베딩 코사인)은 점수 척도가 달라 그대로 더할 수 없습니다.
 * 순위만 쓰는 RRF 는 척도를 맞출 필요가 없고, 한쪽에만 나온 문서도 살립니다.
 * "층간소음"처럼 법령 용어와 같은 말은 키워드가, "윗집 발망치"처럼 다른 말은 임베딩이 찾습니다.
 * 랭킹 목록 R개, 각 길이 L 일 때 O(R·L + M log M) (M = 서로 다른 문서 수).
 */
public final class RankFusion {

	public record Fused(long id, double score) {
	}

	private RankFusion() {
	}

	public static List<Fused> rrf(List<List<Long>> rankings, int k) {
		Map<Long, Double> scores = new LinkedHashMap<>();
		for (List<Long> ranking : rankings) {
			for (int i = 0; i < ranking.size(); i++) scores.merge(ranking.get(i), 1.0 / (k + i + 1), Double::sum);
		}
		return scores.entrySet().stream().map(e -> new Fused(e.getKey(), e.getValue()))
				.sorted(Comparator.comparingDouble(Fused::score).reversed()).toList();
	}
}
