package com.ssafy.court.batch.domain;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import lombok.Data;

/** 주간 판례집 (weekly_report) */
@Data
public class WeeklyReport {
	private Long reportId;
	private LocalDate weekStart;
	private String pdfPath;
	private int caseCount;
	private String overview;
	private boolean aiUsed;
	private LocalDateTime createdAt;
	private List<WeeklyCase> cases = new ArrayList<>();
}
