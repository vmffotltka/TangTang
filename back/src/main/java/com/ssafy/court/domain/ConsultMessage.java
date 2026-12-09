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

	public static ConsultMessage of(Long caseId, Long memberId, String side, String role, String content) {
		return new ConsultMessage(null, caseId, memberId, side, role, content, null);
	}
}
