package com.ssafy.court.controller;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DataAccessException;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import lombok.RequiredArgsConstructor;

@RestController
@RequiredArgsConstructor
public class HealthController {

	private final JdbcTemplate jdbc;

	@Value("${court.revision:local}")
	private String revision;

	@GetMapping("/api/health")
	public ResponseEntity<String> health() {
		try {
			jdbc.queryForObject("SELECT EXISTS(SELECT 1 FROM trial_case)", Integer.class);
			return ResponseEntity.ok(revision);
		} catch (DataAccessException e) {
			return ResponseEntity.status(503).build();
		}
	}
}
