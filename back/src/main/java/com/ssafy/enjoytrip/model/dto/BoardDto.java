package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

import lombok.Data;
import lombok.NoArgsConstructor;

/** board (+ v_board 의 작성자 이름 · 댓글 수 · QnA 답변 여부) */
@Data
@NoArgsConstructor
public class BoardDto {

	/* 화면 표시용 시각 (yyyy-MM-dd HH:mm) */
	private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

	private int articleNo;
	private String boardType;
	private String memberId;
	private String memberName;
	private String subject;
	private String content;
	private int hit;
	private boolean secret; // QnA 비밀글
	private int commentCount; // v_board 의 댓글 수
	private boolean answered; // v_board 의 QnA 답변 여부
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

	public boolean isQna() {
		return "qna".equals(boardType);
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
