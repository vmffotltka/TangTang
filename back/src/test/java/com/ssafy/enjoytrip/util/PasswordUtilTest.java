package com.ssafy.enjoytrip.util;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

class PasswordUtilTest {

	@Test
	void hashMatchesOnlyOriginalPassword() {
		String hash = PasswordUtil.hash("ssafy1234");
		assertTrue(PasswordUtil.matches("ssafy1234", hash));
		assertFalse(PasswordUtil.matches("ssafy12345", hash));
	}

	@Test
	void samePasswordGetsDifferentSalt() {
		assertNotEquals(PasswordUtil.hash("ssafy1234"), PasswordUtil.hash("ssafy1234"));
	}

	@Test
	void seedAccountHashFromSqlMatches() {
		// db/enjoytrip.sql 의 admin 계정 (admin1234)
		assertTrue(PasswordUtil.matches("admin1234",
				"pbkdf2$120000$74CLVbuXuXF4tY+3vGrv6g==$45prTQJnrfSiLWrspzx7lQ0LtxBXy1tqdU/2y7yNvMQ="));
	}

	@Test
	void malformedHashNeverMatches() {
		assertFalse(PasswordUtil.matches("x", "plain-text"));
		assertFalse(PasswordUtil.matches("x", null));
	}

	@Test
	void temporaryPasswordSatisfiesSignupRule() {
		for (int i = 0; i < 100; i++) {
			assertTrue(PasswordUtil.temporaryPassword().matches("^(?=.*[A-Za-z])(?=.*\\d).{8,20}$"));
		}
	}
}
