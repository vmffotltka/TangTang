package com.ssafy.court.domain;

import java.time.LocalDateTime;
import java.util.List;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.ssafy.court.common.JsonUtil;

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
	/** 휴정 때 의뢰인이 정한 작전 - 상대와 방청객에게는 내용 없이 instructed 만 보입니다. */
	private String instruction;
	private boolean instructed;
	/** 이 변론이 인용한 법령 · 판례 (JSON) */
	@JsonIgnore
	private String groundsJson;
	private LocalDateTime createdAt;

	public boolean isInstructed() {
		return instructed || instruction != null;
	}

	public Object getGrounds() {
		return JsonUtil.plain(groundsJson, List.of());
	}
}
