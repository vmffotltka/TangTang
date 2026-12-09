package com.ssafy.enjoytrip.batch.domain;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import lombok.Data;

/** 여행 뉴스 데일리 리포트 (news_report) - 배치 실행 1회가 1건을 만듭니다. */
@Data
public class NewsReport {

	public static final String COLLECTED = "COLLECTED";
	public static final String SUMMARIZED = "SUMMARIZED";
	public static final String COMPLETED = "COMPLETED";
	public static final String FAILED = "FAILED";

	private int reportId;
	private LocalDate reportDate;
	private Long jobExecutionId;
	private String triggerType = "schedule";
	private String status = COLLECTED;
	private String sourceName = "";
	private String collectMessage = "";
	private int foundCount;
	private int insertedCount;
	private int articleCount;
	private String headline = "";
	private String overview = "";
	private String overviewEn = "";
	private boolean aiUsed;
	private String aiMessage = "";
	private String pdfFile;
	private String errorMessage = "";
	private LocalDateTime createdAt;
	private LocalDateTime updatedAt;

	/** 상세 조회 · PDF 에서만 채움 */
	private List<NewsReportRegion> regions = new ArrayList<>();
	private List<NewsReportItem> items = new ArrayList<>();
}
