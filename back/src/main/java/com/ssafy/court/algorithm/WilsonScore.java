package com.ssafy.court.algorithm;

/**
 * 알고리즘 #1 - Wilson score 신뢰구간 하한 (인기 사건 · 한 줄 의견 정렬, F21)
 *
 * <pre>
 * score = (p̂ + z²/2n − z·√(p̂(1−p̂)/n + z²/4n²)) / (1 + z²/n),  z = 1.96 (95%)
 * </pre>
 *
 * 표가 적으면 구간이 넓어져 하한이 낮아지므로, 추천 2/2(100%) 가 800/900(89%) 보다 위로 가지 않습니다.
 * 갱신 O(1) - 추천이 생길 때마다 해당 항목의 (up, n) 만으로 다시 계산해 컬럼에 저장하고, 목록은 인덱스로 정렬 조회합니다.
 */
public final class WilsonScore {

	public static final double Z_95 = 1.96;

	private WilsonScore() {
	}

	public static double lowerBound(long positive, long total) {
		return lowerBound(positive, total, Z_95);
	}

	public static double lowerBound(long positive, long total, double z) {
		if (total <= 0) return 0;
		if (positive < 0 || positive > total) throw new IllegalArgumentException("0 <= positive <= total 이어야 합니다.");
		double n = total;
		double p = positive / n;
		double z2 = z * z;
		double centre = p + z2 / (2 * n);
		double margin = z * Math.sqrt(p * (1 - p) / n + z2 / (4 * n * n));
		return (centre - margin) / (1 + z2 / n);
	}
}
