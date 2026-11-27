package com.ssafy.enjoytrip.model.dao;

import java.time.LocalDateTime;
import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.NewsDto;

/** news - SQL 은 resources/mappers/news.xml */
@Mapper
public interface NewsDao {

	/** 같은 URL 이 이미 있으면 건너뜀(insert ignore). 새로 저장한 건수 반환 - newsList 가 비어 있으면 호출하지 않음 */
	int insertNews(@Param("newsList") List<NewsDto> newsList);

	/** region 이 비어 있으면 전체, 최신 기사 순 */
	List<NewsDto> listNews(@Param("region") String region, @Param("limit") int limit);

	/** 저장된 기사의 지역 목록 */
	List<String> listRegions();

	/** 저장된 기사 제목 (크롤링 시 같은 사건 기사 중복 제거용) */
	List<String> listRecentTitles(int limit);

	LocalDateTime getLastCollectedAt();
}
