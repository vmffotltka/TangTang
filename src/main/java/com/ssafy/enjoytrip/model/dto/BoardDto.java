package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

import lombok.Data;
import lombok.NoArgsConstructor;

/** board (+ v_board 의 작성자 이름 · 댓글 수) */
@Data
@NoArgsConstructor
public class BoardDto {

	/* JSP 표시용 (fmt:formatDate 는 java.time 을 지원하지 않음) */
	private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

	private int articleNo;
	private String boardType;
	private String memberId;
	private String memberName;
	private String subject;
	private String content;
	private int hit;
	private int commentCount; // v_board 의 댓글 수
	private LocalDateTime registerTime;
	private LocalDateTime updateTime;

	public BoardDto(String boardType, String subject, String content) {
		this.boardType = boardType;
		this.subject = subject;
		this.content = content;
	}

	public boolean isNotice() {
		return "notice".equals(boardType);
	}

	public boolean isModified() {
		return updateTime != null && !updateTime.equals(registerTime);
	}

	public String getRegisterDate() {
		return registerTime == null ? "" : registerTime.toLocalDate().toString();
	}

	public String getRegisterTimeText() {
		return registerTime == null ? "" : registerTime.format(DATE_TIME);
	}

	public String getUpdateTimeText() {
		return updateTime == null ? "" : updateTime.format(DATE_TIME);
	}
}
