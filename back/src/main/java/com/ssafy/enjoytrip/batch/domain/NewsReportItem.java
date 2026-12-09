package com.ssafy.enjoytrip.batch.domain;

import java.time.LocalDate;

import lombok.Data;

/** 리포트에 담은 기사 (news_report_item + news + sido 이름) */
@Data
public class NewsReportItem {

	private int reportId;
	private int newsId;
	private String title;
	private String summary = "";
	private String source = "";
	private String url;
	private String sidoCode;
	private String region;
	private LocalDate publishDate;
	private String oneLine = ""; // 기사 한 줄 요약 (AI, 없으면 기사 요약문)
}
