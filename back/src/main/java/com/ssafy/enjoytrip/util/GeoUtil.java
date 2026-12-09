package com.ssafy.enjoytrip.util;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Deque;
import java.util.List;

public final class GeoUtil {

	private GeoUtil() {
	}

	/** 두 좌표 사이 직선거리 (m, 하버사인) */
	public static double distance(double lat1, double lng1, double lat2, double lng2) {
		double dLat = Math.toRadians(lat2 - lat1);
		double dLng = Math.toRadians(lng2 - lng1);
		double h = Math.pow(Math.sin(dLat / 2), 2)
				+ Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2)) * Math.pow(Math.sin(dLng / 2), 2);
		return 2 * 6371000 * Math.asin(Math.sqrt(h));
	}

	/** 국내 좌표 범위 (공공데이터에 좌표가 잘못 들어간 관광지 제외용) */
	public static boolean inKorea(double lat, double lng) {
		return lat >= 33 && lat <= 39 && lng >= 124 && lng <= 132;
	}

	/**
	 * 선 단순화 (Douglas-Peucker) - 모양은 그대로 두고 거의 일직선인 중간 점을 뺌 (도로 좌표 수천 개 → 수백 개)
	 * @param path      [위도, 경도] 목록
	 * @param tolerance 원래 선에서 벗어나도 되는 거리 (m)
	 * @return 처음 · 끝 점을 포함한 새 목록
	 */
	public static List<double[]> simplify(List<double[]> path, double tolerance) {
		int n = path.size();
		if (n < 3) return new ArrayList<>(path);
		// 좁은 범위라 위도 · 경도를 평면 좌표(m)로 바꿔 계산
		double cos = Math.cos(Math.toRadians(path.get(0)[0]));
		double[][] xy = new double[n][];
		for (int i = 0; i < n; i++) xy[i] = new double[] { path.get(i)[1] * 111_320 * cos, path.get(i)[0] * 110_540 };

		boolean[] keep = new boolean[n];
		keep[0] = keep[n - 1] = true;
		Deque<int[]> stack = new ArrayDeque<>();
		stack.push(new int[] { 0, n - 1 });
		while (!stack.isEmpty()) {
			int[] range = stack.pop();
			int from = range[0], to = range[1], farthest = -1;
			double max = tolerance;
			for (int i = from + 1; i < to; i++) {
				double d = segmentDistance(xy[i], xy[from], xy[to]);
				if (d > max) {
					max = d;
					farthest = i;
				}
			}
			if (farthest < 0) continue;
			keep[farthest] = true;
			stack.push(new int[] { from, farthest });
			stack.push(new int[] { farthest, to });
		}
		List<double[]> result = new ArrayList<>();
		for (int i = 0; i < n; i++) {
			if (keep[i]) result.add(path.get(i));
		}
		return result;
	}

	/** 점 p 에서 선분 ab 까지 거리 (평면) */
	private static double segmentDistance(double[] p, double[] a, double[] b) {
		double dx = b[0] - a[0], dy = b[1] - a[1];
		double len2 = dx * dx + dy * dy;
		double t = len2 == 0 ? 0 : Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / len2));
		return Math.hypot(p[0] - (a[0] + t * dx), p[1] - (a[1] + t * dy));
	}
}
