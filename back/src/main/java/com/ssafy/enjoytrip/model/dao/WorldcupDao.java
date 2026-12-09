package com.ssafy.enjoytrip.model.dao;

import java.util.Collection;
import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.AttractionDto;

@Mapper
public interface WorldcupDao {

	List<AttractionDto> searchCandidates(@Param("sidoCode") String sidoCode, @Param("keywords") List<String> keywords, @Param("limit") int limit, @Param("includeShopping") boolean includeShopping);

	/** 기준 좌표 주변(사각 범위)의 저장된 관광지를 사진 있는 곳 우선, 가까운 순으로. 코스를 채울 때 씁니다. */
	List<AttractionDto> findNearby(@Param("lat") double lat, @Param("lng") double lng, @Param("dLat") double dLat, @Param("dLng") double dLng,
			@Param("excludeIds") Collection<String> excludeIds, @Param("limit") int limit);
}
