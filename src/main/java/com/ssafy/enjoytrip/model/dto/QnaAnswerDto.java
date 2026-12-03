package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

import lombok.Data;

/** QnA 답변 (qna_answer + 답변한 관리자 이름) */
@Data
public class QnaAnswerDto {

	private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

	private int articleNo;
	private String memberId;
	private String memberName;
	private String content;
	private LocalDateTime registerTime;
	private LocalDateTime updateTime;

	public String getRegisterTimeText() {
		return registerTime == null ? "" : registerTime.format(DATE_TIME);
	}

	public String getUpdateTimeText() {
		return updateTime == null ? "" : updateTime.format(DATE_TIME);
	}
}
