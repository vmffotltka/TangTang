package com.ssafy.enjoytrip.model.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;

import com.ssafy.enjoytrip.model.dto.HotplaceDto;

/** hotplace - SQL 은 resources/mappers/hotplace.xml */
@Mapper
public interface HotplaceDao {

	/** 핫플 저장 - 발급된 번호는 hotplace.id 에 채워짐 */
	int insertHotplace(HotplaceDto hotplace);

	/** 전체 핫플 (최근 등록 순) */
	List<HotplaceDto> listHotplace();

	HotplaceDto getHotplace(int hotplaceId);

	int deleteHotplace(int hotplaceId);
}
