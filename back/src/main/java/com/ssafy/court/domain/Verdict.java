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
	/** 법령 근거 (RAG) - [{ref, title, excerpt, url}] JSON. 검색된 조문 중 판결이 실제 인용한 것만 */
	private String citedLaws;
	private String publicStats;
	private String plannerTrace;
	private String juryResult;
	private int juryP;
	private int juryD;
	private int jurySettle;
	private Boolean isMatched;
	private LocalDateTime createdAt;
}
