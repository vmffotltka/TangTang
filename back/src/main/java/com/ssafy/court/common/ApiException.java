package com.ssafy.court.common;

import lombok.Getter;

/** 서비스 계층에서 던지는 예외 - HTTP 상태 코드와 사용자에게 보여줄 메시지를 함께 담습니다. */
@Getter
public class ApiException extends RuntimeException {
	private static final long serialVersionUID = 1L;
	private final int status;

	public ApiException(int status, String message) {
		super(message);
		this.status = status;
	}

	public static ApiException badRequest(String message) { return new ApiException(400, message); }
	public static ApiException unauthorized() { return new ApiException(401, "로그인이 필요합니다."); }
	public static ApiException forbidden(String message) { return new ApiException(403, message); }
	public static ApiException notFound(String what) { return new ApiException(404, what + "을(를) 찾을 수 없습니다."); }
	public static ApiException conflict(String message) { return new ApiException(409, message); }
}
