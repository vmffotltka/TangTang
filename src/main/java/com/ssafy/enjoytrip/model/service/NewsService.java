package com.ssafy.enjoytrip.model.service;

import java.time.LocalDateTime;
import java.util.List;

import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.NewsDto;

public interface NewsService {

	/** 크롤링 결과 { 사용한 출처, 고른 기사 수, 새로 저장한 건수 } */
	record CollectResult(String sourceName, int found, int inserted) {
	}

	List<NewsDto> listNews(String region);

	/** 화면에 보여줄 지역 순서 (서울, 부산, ... 다음 그 외) */
	List<String> listRegions();

	LocalDateTime getLastCollectedAt();

	/** 관광지 뉴스 크롤링 → DB 저장 (관리자) */
	CollectResult collect(MemberDto admin);
}
