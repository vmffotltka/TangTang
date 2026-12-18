package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

/** 라이브 배심 세션 - 발표장에서 진행자가 사건을 띄우고 청중이 QR 로 들어와 투표합니다. */
@Data
public class LiveSession {
	private Long sessionId;
	private String code;
	private Long hostId;
	private Long caseId;
	/** LOBBY / VOTING / JUDGING / REVEALED / FAILED */
	private String phase;
	private LocalDateTime createdAt;
}
