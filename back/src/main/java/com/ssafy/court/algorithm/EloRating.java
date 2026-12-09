package com.ssafy.court.algorithm;

/**
 * 알고리즘 #2 - Elo 레이팅 (배심원 논리력 점수, F03 · F21)
 *
 * <pre>
 * D  = 1500 + 400 · (1 − |2p − 1|)        p = 원고 득표율 (50% 에 가까울수록 박빙 = 어려운 사건)
 * E  = 1 / (1 + 10^((D − R) / 400))       배심원이 다수결을 맞힐 기대 확률
 * R' = R + K · (S − E)                    S = 다수결과 같으면 1, 다르면 0
 * </pre>
 *
 * 박빙 사건(D 높음)을 맞히면 크게 오르고, 일방적인 사건(D 낮음)을 틀리면 크게 내려갑니다.
 * 투표가 블라인드라 다수를 따라가는 방식으로 점수를 얻을 수 없습니다. 사건당 O(m) (m = 투표한 배심원 수).
 */
public final class EloRating {

	public static final int INITIAL = 1500;
	public static final int K = 32;

	private EloRating() {
	}

	/** 사건 난이도 D (p = 원고 득표율, 0~1) */
	public static double difficulty(double plaintiffRatio) {
		double p = Math.max(0, Math.min(1, plaintiffRatio));
		return 1500 + 400 * (1 - Math.abs(2 * p - 1));
	}

	public static double expected(double rating, double difficulty) {
		return 1 / (1 + Math.pow(10, (difficulty - rating) / 400));
	}

	public static int update(int rating, double difficulty, boolean correct) {
		double s = correct ? 1 : 0;
		return (int) Math.round(rating + K * (s - expected(rating, difficulty)));
	}
}
