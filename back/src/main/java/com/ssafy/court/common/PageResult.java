package com.ssafy.court.common;

import java.util.List;

/** 목록 응답 (페이지네이션) */
public record PageResult<T>(List<T> items, int page, int size, long total) {

	public int totalPages() {
		return (int) Math.max(1, Math.ceil(total / (double) size));
	}

	public static int offset(int page, int size) {
		return Math.max(0, page - 1) * size;
	}
}
