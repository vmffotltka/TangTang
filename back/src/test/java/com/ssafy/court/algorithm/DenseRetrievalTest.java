package com.ssafy.court.algorithm;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.within;

import java.util.List;

import org.junit.jupiter.api.Test;

/** 임베딩 벡터 저장 · 코사인 상위 K · RRF 결합 */
class DenseRetrievalTest {

	@Test
	void float32RoundTrip() {
		float[] v = { 0.5f, -1.25f, 3.0f, 1e-7f };
		assertThat(DenseVectors.decode(DenseVectors.encode(v))).containsExactly(v);
		assertThat(DenseVectors.encode(v)).hasSize(16);
	}

	@Test
	void topKOrdersByCosineAndDropsBelowMinimum() {
		List<DenseVectors.Doc> docs = List.of(
				DenseVectors.Doc.of(1, new float[] { 1, 0 }),
				DenseVectors.Doc.of(2, new float[] { 1, 1 }),
				DenseVectors.Doc.of(3, new float[] { 0, 1 }),
				DenseVectors.Doc.of(4, new float[] { -1, 0 }));
		List<DenseVectors.Scored> top = DenseVectors.topK(new float[] { 2, 0.2f }, docs, 3, 0.2);
		assertThat(top).extracting(DenseVectors.Scored::id).containsExactly(1L, 2L);
		assertThat(top.get(0).score()).isCloseTo(0.995, within(0.001));
	}

	@Test
	void rrfRewardsDocumentsRankedHighInBothLists() {
		// 3 은 양쪽 모두 2위 - 한쪽에서만 1위인 1 · 2 보다 위
		List<RankFusion.Fused> fused = RankFusion.rrf(List.of(List.of(1L, 3L, 4L), List.of(2L, 3L)), 60);
		assertThat(fused.get(0).id()).isEqualTo(3L);
		assertThat(fused.get(0).score()).isCloseTo(2.0 / 62, within(1e-9));
		assertThat(fused).extracting(RankFusion.Fused::id).containsExactlyInAnyOrder(1L, 2L, 3L, 4L);
	}

	@Test
	void rrfWithOneEmptyListKeepsTheOtherOrder() {
		assertThat(RankFusion.rrf(List.of(List.of(5L, 6L), List.of()), 60)).extracting(RankFusion.Fused::id).containsExactly(5L, 6L);
	}
}
