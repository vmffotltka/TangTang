package com.ssafy.court.ai;

/** AI 를 쓸 수 없을 때 (모델 꺼짐, 네트워크 오류, 형식이 맞지 않는 응답, 호출 상한 초과) */
public class AiException extends RuntimeException {
	private static final long serialVersionUID = 1L;

	public AiException(String message) {
		super(message);
	}

	public AiException(String message, Throwable cause) {
		super(message, cause);
	}
}
