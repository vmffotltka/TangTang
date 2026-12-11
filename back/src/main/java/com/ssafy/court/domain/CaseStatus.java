package com.ssafy.court.domain;

/** 사건 상태 (기획서 2장 재판 7단계 + 휴정) */
public enum CaseStatus {
	FILED("사건 접수"), CONSULTING("변호사 상담"), ARGUING("변론 공방"), DELIBERATING("배심원 심리"),
	JUDGING("AI 판결"), SENTENCED("선고"), RECESS("휴정"), CLOSED("합의 종료"), DELETED("삭제");

	private final String label;

	CaseStatus(String label) {
		this.label = label;
	}

	public String label() {
		return label;
	}
}
