package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

@Data
public class JuryVote {
	private Long voteId;
	private Long caseId;
	private Long memberId;
	private String choice;
	private String opinion;
	private int likeCount;
	private int dislikeCount;
	private double wilsonScore;
	private LocalDateTime createdAt;
	private Long createdAtMillis;
	private String nickname;
	private Integer elo;
}
