package com.ssafy.enjoytrip.util;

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
}
