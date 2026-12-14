package com.ssafy.court.common;

import java.util.Map;

import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.servlet.resource.NoResourceFoundException;

import lombok.extern.slf4j.Slf4j;

@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

	@ExceptionHandler(ApiException.class)
	public ResponseEntity<Map<String, Object>> api(ApiException e) {
		return ResponseEntity.status(e.getStatus()).body(Map.of("status", e.getStatus(), "message", e.getMessage()));
	}

	@ExceptionHandler(MethodArgumentNotValidException.class)
	public ResponseEntity<Map<String, Object>> invalid(MethodArgumentNotValidException e) {
		String message = e.getBindingResult().getFieldErrors().stream().findFirst()
				.map(f -> f.getDefaultMessage()).orElse("입력값을 확인하세요.");
		return ResponseEntity.badRequest().body(Map.of("status", 400, "message", message));
	}

	@ExceptionHandler(DuplicateKeyException.class)
	public ResponseEntity<Map<String, Object>> duplicate(DuplicateKeyException e) {
		return ResponseEntity.status(409).body(Map.of("status", 409, "message", "이미 등록된 값입니다."));
	}

	@ExceptionHandler(NoResourceFoundException.class)
	public ResponseEntity<Map<String, Object>> noSuchPath(NoResourceFoundException e) {
		return ResponseEntity.status(404).body(Map.of("status", 404, "message", "없는 주소입니다."));
	}

	@ExceptionHandler(Exception.class)
	public ResponseEntity<Map<String, Object>> unknown(Exception e) {
		log.error("처리하지 못한 오류", e);
		return ResponseEntity.status(500).body(Map.of("status", 500, "message", "서버 오류가 발생했습니다."));
	}
}
