package com.ssafy.enjoytrip.batch.domain;

import java.util.Arrays;
import java.util.List;

import lombok.Data;

/** 리포트의 지역별 요약 (news_report_region) */
@Data
public class NewsReportRegion {

	private int reportId;
	private String sidoCode;
	private String region; // sido.sido_name
	private int articleCount;
	private String summary = "";
	private String keywords = ""; // 쉼표로 구분

	public List<String> getKeywordList() {
		return keywords == null || keywords.isBlank() ? List.of()
				: Arrays.stream(keywords.split(",")).map(String::strip).filter(k -> !k.isEmpty()).toList();
	}
}
