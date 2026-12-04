package com.ssafy.enjoytrip.util;

import java.util.List;

/**
 * 지도 위에 그린 선(위도 · 경도 목록) 계산 - 낙서 코스에서 씀
 * 선 근처 좁은 범위라 위도 · 경도를 평면 좌표(m)로 바꿔 계산 (수십 km 안에서는 오차가 작음)
 */
public final class PathGeo {

	private final double lat0;
	private final double lng0;
	private final double cos;
	private final double[][] xy;
	/** 선의 처음부터 각 점까지 거리 (m) */
	private final double[] cumulative;

	/** 점 하나를 선에 비춰 본 결과: 선을 따라 처음부터의 거리(m) · 선에서 떨어진 거리(m) */
	public record Projection(double along, double offset) {
	}

	public PathGeo(List<double[]> path) {
		if (path.size() < 2) throw new IllegalArgumentException("선은 두 점 이상이어야 합니다.");
		lat0 = path.get(0)[0];
		lng0 = path.get(0)[1];
		cos = Math.cos(Math.toRadians(lat0));
		xy = new double[path.size()][];
		cumulative = new double[path.size()];
		for (int i = 0; i < path.size(); i++) {
			xy[i] = toXy(path.get(i)[0], path.get(i)[1]);
			if (i > 0) cumulative[i] = cumulative[i - 1] + Math.hypot(xy[i][0] - xy[i - 1][0], xy[i][1] - xy[i - 1][1]);
		}
	}

	private double[] toXy(double lat, double lng) {
		return new double[] { (lng - lng0) * 111_320 * cos, (lat - lat0) * 110_540 };
	}

	/** 선 전체 길이 (m) */
	public double length() {
		return cumulative[cumulative.length - 1];
	}

	/** 선에서 가장 가까운 지점까지의 거리와, 그 지점이 선의 처음에서 얼마나 떨어져 있는지 */
	public Projection project(double lat, double lng) {
		double[] p = toXy(lat, lng);
		double bestOffset = Double.MAX_VALUE, bestAlong = 0;
		for (int i = 1; i < xy.length; i++) {
			double[] a = xy[i - 1], b = xy[i];
			double dx = b[0] - a[0], dy = b[1] - a[1];
			double len2 = dx * dx + dy * dy;
			double t = len2 == 0 ? 0 : Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / len2));
			double offset = Math.hypot(p[0] - (a[0] + t * dx), p[1] - (a[1] + t * dy));
			if (offset < bestOffset) {
				bestOffset = offset;
				bestAlong = cumulative[i - 1] + t * Math.sqrt(len2);
			}
		}
		return new Projection(bestAlong, bestOffset);
	}

	/** 선의 처음에서 along(m) 만큼 간 지점 [위도, 경도] */
	public double[] pointAt(double along) {
		double target = Math.max(0, Math.min(along, length()));
		for (int i = 1; i < xy.length; i++) {
			if (cumulative[i] < target && i < xy.length - 1) continue;
			double seg = cumulative[i] - cumulative[i - 1];
			double t = seg == 0 ? 0 : (target - cumulative[i - 1]) / seg;
			double x = xy[i - 1][0] + (xy[i][0] - xy[i - 1][0]) * t;
			double y = xy[i - 1][1] + (xy[i][1] - xy[i - 1][1]) * t;
			return new double[] { lat0 + y / 110_540, lng0 + x / (111_320 * cos) };
		}
		return new double[] { lat0, lng0 };
	}
}
