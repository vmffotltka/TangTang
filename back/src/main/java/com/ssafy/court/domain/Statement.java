package com.ssafy.court.domain;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import lombok.Data;

/** 진술서 - 사실(FACT), 주장(CLAIM), 증거(EVIDENCE) 항목으로 구조화 */
@Data
public class Statement {
	private Long statementId;
	private Long caseId;
	private String side;
	private boolean publicDefender;
	private boolean confirmed;
	private LocalDateTime confirmedAt;
	/** 공개하고 배심원을 받는 데 동의 */
	private boolean openToJury;
	private String instruction;
	private boolean instructionUsed;
	private List<StatementItem> items = new ArrayList<>();
}
