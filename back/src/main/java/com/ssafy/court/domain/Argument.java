package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

/** 변론 - 1 모두진술, 2 반박, 3 최종변론 */
@Data
public class Argument {
	private Long argumentId;
	private Long caseId;
	private String side;
	private int round;
	private String content;
	private String summary;
	private String instruction;
	private LocalDateTime createdAt;
}
