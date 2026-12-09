package com.ssafy.enjoytrip.model.dto;

import java.util.List;

/** 게시판 목록 한 페이지 + 페이지 번호 네비게이션 (한 번에 naviSize 개 번호 표시) */
public class PageNavigation<T> {

	private final List<T> list;
	private final int currentPage;
	private final int totalCount;
	private final int totalPage;
	private final int startPage;
	private final int endPage;

	public PageNavigation(List<T> list, int currentPage, int totalCount, int pageSize, int naviSize) {
		this.list = list;
		this.totalCount = totalCount;
		this.totalPage = Math.max(1, (totalCount + pageSize - 1) / pageSize);
		this.currentPage = Math.min(Math.max(1, currentPage), totalPage);
		this.startPage = (this.currentPage - 1) / naviSize * naviSize + 1;
		this.endPage = Math.min(startPage + naviSize - 1, totalPage);
	}

	/** 범위를 벗어난 페이지 번호를 1 ~ 마지막 페이지로 맞춤 */
	public static int clampPage(int page, int totalCount, int pageSize) {
		int totalPage = Math.max(1, (totalCount + pageSize - 1) / pageSize);
		return Math.min(Math.max(1, page), totalPage);
	}

	public List<T> getList() {
		return list;
	}

	public int getCurrentPage() {
		return currentPage;
	}

	public int getTotalCount() {
		return totalCount;
	}

	public int getTotalPage() {
		return totalPage;
	}

	public int getStartPage() {
		return startPage;
	}

	public int getEndPage() {
		return endPage;
	}

	public boolean isFirst() {
		return currentPage == 1;
	}

	public boolean isLast() {
		return currentPage == totalPage;
	}
}
