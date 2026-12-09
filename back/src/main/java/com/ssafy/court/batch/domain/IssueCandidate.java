package com.ssafy.court.batch.domain;

/** AI 가 뉴스 한 건을 "양쪽 입장이 갈리는 생활 논쟁"으로 바꾼 결과 (F903) */
public record IssueCandidate(boolean suitable, String title, String category, String summary, String plaintiffClaim,
		String defendantClaim, int debateScore, boolean aiUsed) {
}
