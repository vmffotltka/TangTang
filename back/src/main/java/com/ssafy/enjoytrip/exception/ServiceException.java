package com.ssafy.enjoytrip.exception;

/**
 * 사용자에게 그대로 보여줄 수 있는 오류 (입력값 오류, 권한 없음, 외부 API 오류 등)
 * status 는 JSON 응답일 때의 HTTP 상태 코드입니다.
 */
public class ServiceException extends RuntimeException {

	private static final long serialVersionUID = 1L;

	private final int status;

	public ServiceException(int status, String message) {
		super(message);
		this.status = status;
	}

	public ServiceException(int status, String message, Throwable cause) {
		super(message, cause);
		this.status = status;
	}

	public static ServiceException badRequest(String message) {
		return new ServiceException(400, message);
	}

	public static ServiceException unauthorized() {
		return new ServiceException(401, "로그인이 필요합니다.");
	}

	public static ServiceException forbidden(String message) {
		return new ServiceException(403, message);
	}

	public static ServiceException notFound(String message) {
		return new ServiceException(404, message);
	}

	public int getStatus() {
		return status;
	}
}
