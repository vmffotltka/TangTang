package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

@Data
public class Qna {
	private Long qnaId;
	private Long memberId;
	private String nickname;
	private String title;
	private String content;
	private String answer;
	private Long answeredBy;
	private String answererNickname;
	private String status;
	private LocalDateTime createdAt;
	private LocalDateTime answeredAt;
}
