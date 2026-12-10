package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

/** 판결문 - 주문, 이유, 형량, 인용 판례 (+ 배심원 결과 비교) */
@Data
public class Verdict {
	private Long verdictId;
	private Long caseId;
	private int instance;
	private String ruling;
	private String orderText;
	private String reason;
	private String penalty;
	private String citedPrecedents;
	private String publicStats;
	private String plannerTrace;
	private String juryResult;
	private int juryP;
	private int juryD;
	private int jurySettle;
	private Boolean isMatched;
	private LocalDateTime createdAt;
}
