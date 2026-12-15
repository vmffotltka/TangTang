package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class ConsultMessage {
	private Long messageId;
	private Long caseId;
	private Long memberId;
	private String side;
	private String role;
	private String content;
	private LocalDateTime createdAt;
	/** 답에 나온 조문 중 실제로 있는 것 (화면의 근거 칩, DB 에 저장하지 않음) */
	private java.util.List<java.util.Map<String, Object>> laws;

	public static ConsultMessage of(Long caseId, Long memberId, String side, String role, String content) {
		return new ConsultMessage(null, caseId, memberId, side, role, content, null, null);
	}
}
