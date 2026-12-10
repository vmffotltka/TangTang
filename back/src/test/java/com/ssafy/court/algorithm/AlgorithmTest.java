package com.ssafy.court.algorithm;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.stream.IntStream;

import org.junit.jupiter.api.Test;

class AlgorithmTest {

	@Test
	void wilson_적은표의_만점은_많은표의_높은비율보다_아래() {
		double fewPerfect = WilsonScore.lowerBound(2, 2);
		double manyHigh = WilsonScore.lowerBound(800, 900);
		assertThat(fewPerfect).isLessThan(manyHigh);
		assertThat(WilsonScore.lowerBound(0, 0)).isZero();
		assertThat(WilsonScore.lowerBound(10, 10)).isBetween(0.0, 1.0);
	}

	@Test
	void elo_박빙사건을_맞히면_일방적사건보다_많이_오른다() {
		double close = EloRating.difficulty(0.5);
		double lopsided = EloRating.difficulty(0.95);
		assertThat(close).isEqualTo(1900.0);
		int afterClose = EloRating.update(1500, close, true);
		int afterLopsided = EloRating.update(1500, lopsided, true);
		assertThat(afterClose - 1500).isGreaterThan(afterLopsided - 1500);
		// 일방적 사건을 틀리면 크게 내려간다
		assertThat(EloRating.update(1500, lopsided, false)).isLessThan(EloRating.update(1500, close, false));
	}

	@Test
	void tfidf_비슷한_문서가_상위에() {
		List<List<String>> docs = List.of(
				KoreanTokenizer.tokenize("룸메이트가 설거지 당번을 계속 미뤄서 생긴 설거지 분쟁"),
				KoreanTokenizer.tokenize("친구가 더치페이 할 때 배달비를 안 낸 사건"),
				KoreanTokenizer.tokenize("층간소음 때문에 윗집과 다툰 사건"));
		Map<String, Double> idf = TfIdf.inverseDocumentFrequency(docs);
		List<TfIdf.Doc> vectors = new ArrayList<>();
		for (int i = 0; i < docs.size(); i++) {
			Map<String, Double> v = TfIdf.vectorize(docs.get(i), idf, 1);
			vectors.add(new TfIdf.Doc(i, v, TfIdf.norm(v)));
		}
		Map<String, Double> q = TfIdf.vectorize(KoreanTokenizer.tokenize("설거지 당번 문제로 룸메이트와 싸움"), idf, 1);
		List<TfIdf.Scored> top = TfIdf.topK(q, vectors, 2, 0);
		assertThat(top).isNotEmpty();
		assertThat(top.get(0).id()).isEqualTo(0L);
	}

	@Test
	void tokenizer_조사를_뗀다() {
		assertThat(KoreanTokenizer.tokenize("룸메이트가 설거지를 미뤘다")).contains("룸메이트", "설거지");
	}

	@Test
	void 층화추출_새_사건도_노출된다() {
		List<Integer> votes = new ArrayList<>();
		IntStream.range(0, 30).forEach(i -> votes.add(100 + i)); // 인기 사건 30건
		IntStream.range(0, 5).forEach(i -> votes.add(i)); // 새 사건 5건
		List<Integer> picked = StratifiedSampler.sample(votes, v -> v, 10, new Random(7));
		assertThat(picked).hasSize(10);
		assertThat(picked.stream().filter(v -> v < 10).count()).isGreaterThanOrEqualTo(5);
	}
}
