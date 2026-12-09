package com.ssafy.court.algorithm;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;
import java.util.function.ToIntFunction;

/**
 * 알고리즘 #4 (추가) - 층화 무작위 추출 + Fisher-Yates 셔플 (메인 "심리 중인 사건" 노출)
 * 투표 수 구간 0~9 / 10~49 / 50+ 세 층으로 나누고, 층마다 셔플한 뒤 5:3:2 비율로 뽑습니다.
 * 표가 적은 새 사건도 노출되어 첫 10표를 빨리 받습니다. 층 분류와 셔플 모두 O(N).
 */
public final class StratifiedSampler {

	private static final int[] BOUNDS = { 10, 50 };
	private static final int[] RATIO = { 5, 3, 2 };

	private StratifiedSampler() {
	}

	public static <T> List<T> sample(List<T> items, ToIntFunction<T> voteCount, int size, Random random) {
		List<List<T>> strata = List.of(new ArrayList<>(), new ArrayList<>(), new ArrayList<>());
		for (T item : items) {
			int votes = voteCount.applyAsInt(item);
			int layer = votes < BOUNDS[0] ? 0 : votes < BOUNDS[1] ? 1 : 2;
			strata.get(layer).add(item);
		}
		strata.forEach(layer -> shuffle(layer, random));

		int ratioSum = RATIO[0] + RATIO[1] + RATIO[2];
		List<T> picked = new ArrayList<>();
		int[] taken = new int[3];
		for (int i = 0; i < 3; i++) {
			int quota = Math.round(size * RATIO[i] / (float) ratioSum);
			taken[i] = Math.min(quota, strata.get(i).size());
			picked.addAll(strata.get(i).subList(0, taken[i]));
		}
		// 한 층이 모자라면 남은 자리는 다른 층에서 채웁니다.
		for (int i = 0; i < 3 && picked.size() < size; i++) {
			List<T> layer = strata.get(i);
			while (taken[i] < layer.size() && picked.size() < size) picked.add(layer.get(taken[i]++));
		}
		shuffle(picked, random);
		return picked;
	}

	/** Fisher-Yates: 뒤에서부터 [0, i] 의 임의 위치와 교환 - 모든 순열이 같은 확률, O(N) */
	public static <T> void shuffle(List<T> list, Random random) {
		for (int i = list.size() - 1; i > 0; i--) {
			int j = random.nextInt(i + 1);
			T tmp = list.get(i);
			list.set(i, list.get(j));
			list.set(j, tmp);
		}
	}
}
