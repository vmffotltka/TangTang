package com.ssafy.court.legal;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.Test;

class CivilCodeChaptersTest {

	@Test
	void tellsBorrowingMoneyFromBorrowingAThing() {
		assertTrue(CivilCodeChapters.of("민법 제603조").startsWith("소비대차"));
		assertTrue(CivilCodeChapters.of("민법 제613조 제2항").startsWith("사용대차"));
		assertTrue(CivilCodeChapters.of("민법 제759조").startsWith("불법행위"));
		assertNull(CivilCodeChapters.of("공동주택관리법 제20조"));
	}
}
