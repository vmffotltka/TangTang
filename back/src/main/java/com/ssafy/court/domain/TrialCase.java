package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

/** 사건 (테이블 trial_case) */
@Data
public class TrialCase {
	private Long caseId;
	private String caseNo;
	private String title;
	private String category;
	private String summary;
	private String relation;
	private String type;
	private String status;
	private Long plaintiffId;
	private Long defendantId;
	private String inviteCode;
	private LocalDateTime responseDeadline;
	private LocalDateTime voteDeadline;
	private int currentRound;
	private int upCount;
	private int downCount;
	private double wilsonScore;
	private int viewCount;
	private Long sourceNewsId;
	private int recessCount;
	private boolean blinded;
	private LocalDateTime sentencedAt;
	private LocalDateTime createdAt;
	private LocalDateTime deletedAt;
	private LocalDateTime closedAt;
	private String closureRequestId;
	private Long closureRequestedBy;
	private LocalDateTime closureRequestedAt;

	// 조회용
	private String plaintiffNickname;
	private String defendantNickname;
	private int voteCount;
	private String ruling;
	private Boolean matched;

	public boolean isParty(Long memberId) {
		return memberId != null && (memberId.equals(plaintiffId) || memberId.equals(defendantId));
	}

	/** 당사자 측 (P / D), 당사자가 아니면 null */
	public String sideOf(Long memberId) {
		if (memberId == null) return null;
		if (memberId.equals(plaintiffId)) return "P";
		if (memberId.equals(defendantId)) return "D";
		return null;
	}

	public boolean isPublicCase() {
		return "PUBLIC".equals(type);
	}

	/** 뉴스로 만든 "오늘의 사건" - 당사자 회원이 없습니다. 공개에 동의한 당사자 사건과 구분합니다. */
	public boolean isNewsCase() {
		return isPublicCase() && plaintiffId == null;
	}

	public boolean isConsultationOnly() {
		return "CONSULT".equals(type);
	}

	public boolean isEnded() {
		return "CLOSED".equals(status) || "DELETED".equals(status);
	}

	public boolean isFinished() {
		return isEnded() || "SENTENCED".equals(status);
	}
}
