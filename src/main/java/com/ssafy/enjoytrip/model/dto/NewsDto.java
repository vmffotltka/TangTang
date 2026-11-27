package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDate;

import lombok.Data;

/** 관광지 뉴스 (news + sido 이름) */
@Data
public class NewsDto {

	private int newsId;
	private String title;
	private String summary = "";
	private String source = "";
	private String url;
	private String region;    // 지역 이름 (sido.sido_name)
	private String sidoCode;  // news.sido_code
	private LocalDate publishDate;
	private long publishedAt; // 크롤링 중 정렬용 (epoch millis, DB 에 저장하지 않음)
}
