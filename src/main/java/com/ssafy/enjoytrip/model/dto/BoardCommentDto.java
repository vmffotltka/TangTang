package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

import lombok.Data;

/** 게시글 댓글 (board_comment + 작성자 이름) */
@Data
public class BoardCommentDto {

	private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

	private int commentId;
	private int articleNo;
	private String memberId;
	private String memberName;
	private String content;
	private LocalDateTime registerTime;

	public String getRegisterTimeText() {
		return registerTime == null ? "" : registerTime.format(DATE_TIME);
	}
}
