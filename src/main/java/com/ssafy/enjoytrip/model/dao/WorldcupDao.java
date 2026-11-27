package com.ssafy.enjoytrip.model.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.AttractionDto;

@Mapper
public interface WorldcupDao {

	List<AttractionDto> searchCandidates(@Param("sidoCode") String sidoCode, @Param("keywords") List<String> keywords, @Param("limit") int limit, @Param("includeShopping") boolean includeShopping);
}
