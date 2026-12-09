package com.ssafy.court.batch.domain;

import java.time.LocalDate;
import java.time.LocalDateTime;

import lombok.Data;

/** 수집 뉴스 (news_source) - 오늘의 사건 Job 의 배치 처리 대상 */
@Data
public class NewsSource {
	private Long newsId;
	private LocalDate runDate;
	private String keyword;
	private String title;
	private String url;
	private String urlHash;
	private String press;
	private String summary;
	private LocalDateTime publishedAt;
	private String status;
	private String rejectReason;
	private String issueCandidate;
	private Integer debateScore;
	private LocalDateTime collectedAt;
	/** 수집 단계에서만 쓰는 생활 키워드 적합도 (DB 컬럼 아님) */
	private int relevance;
}
