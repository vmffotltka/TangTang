package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

/** 신고 (F26) */
@Data
public class Report {
	private Long reportId;
	private Long reporterId;
	private String reporterNickname;
	private String targetType;
	private Long targetId;
	private String reason;
	private String status;
	private String targetPreview;
	private LocalDateTime createdAt;
	private LocalDateTime handledAt;
}
