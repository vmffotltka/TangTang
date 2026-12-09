package com.ssafy.enjoytrip.model.dao;

import java.util.List;
import java.util.Set;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.RegionDto;

/** sido / gugun - SQL 은 resources/mappers/region.xml */
@Mapper
public interface RegionDao {

	List<RegionDto> listSido();

	List<RegionDto> listGugun(String sidoCode);

	/** 구군 목록 저장 (있으면 이름만 갱신) - guguns 가 비어 있으면 호출하지 않습니다. */
	int insertGuguns(@Param("sidoCode") String sidoCode, @Param("guguns") List<RegionDto> guguns);

	boolean existsSido(String sidoCode);

	boolean existsGugun(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode);

	/** 저장된 모든 시도 코드와 구군 키("시도.구군") - 외부 데이터의 지역 코드가 FK 를 어기지 않는지 확인용 */
	Set<String> listRegionKeys();
}
