package com.ssafy.enjoytrip.model.dto;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.Test;

class PageNavigationTest {

	@Test
	void pageRangeOfTen() {
		PageNavigation<String> page = new PageNavigation<>(List.of(), 13, 250, 10, 10);
		assertEquals(25, page.getTotalPage());
		assertEquals(11, page.getStartPage());
		assertEquals(20, page.getEndPage());
	}

	@Test
	void emptyListHasOnePage() {
		PageNavigation<String> page = new PageNavigation<>(List.of(), 5, 0, 10, 10);
		assertEquals(1, page.getCurrentPage());
		assertTrue(page.isFirst() && page.isLast());
	}

	@Test
	void clampPage() {
		assertEquals(1, PageNavigation.clampPage(-3, 15, 10));
		assertEquals(2, PageNavigation.clampPage(99, 15, 10));
	}
}
