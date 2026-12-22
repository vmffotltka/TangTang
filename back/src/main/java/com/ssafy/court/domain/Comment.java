package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

/** 댓글 - 사건 방청석(CASE) · 자유게시판(BOARD) 겸용 */
@Data
public class Comment {
	private Long commentId;
	private String targetType;
	private Long targetId;
	private Long memberId;
	private String nickname;
	/** 작성자 배심원 점수 - 토론창 등급 배지 */
	private Integer elo;
	private String content;
	private boolean blinded;
	private LocalDateTime createdAt;
	private Long createdAtMillis;
}
