package com.ssafy.enjoytrip.model.dao;

import java.time.LocalDateTime;
import java.util.Collection;
import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.ChargerStationDto;
import com.ssafy.enjoytrip.model.dto.RegionDto;
import com.ssafy.enjoytrip.model.dto.RouteChargerDto;

/**
 * ev_charger_station / ev_charger / 코드표 / charger_collect_log - SQL 은 resources/mappers/charger.xml
 * 구군 충전소 교체(삭제 → 코드 → 충전소 → 충전기 → 수집 기록)는 ChargerService 가 한 트랜잭션으로 묶습니다.
 */
@Mapper
public interface ChargerDao {

	/** ev_charger 에 저장할 충전기 한 대 (출력 kW · 상태 갱신 시각은 변환한 값) */
	record ChargerRow(String statId, String chgerId, String type, Integer outputKw, String stat, LocalDateTime statUpdDt) {
	}

	/** 구군 충전소를 마지막으로 받은 시각 (없으면 null) */
	LocalDateTime getCollectedAt(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode);

	/* ---------- 구군 충전소 교체 (한 트랜잭션) ---------- */

	/** 구군의 기존 충전소 삭제 (ev_charger 는 ON DELETE CASCADE) */
	int deleteStations(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode);

	/** 코드표에 없는 충전기 타입 · 상태 코드 등록 (FK 를 지키기 위해) */
	int insertTypeCodes(@Param("codes") Collection<String> codes);

	int insertStatusCodes(@Param("codes") Collection<String> codes);

	/** 충전소 저장 - 다른 구군에 있던 충전소면 이 구군으로 옮김 */
	int upsertStations(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode,
			@Param("stations") List<ChargerStationDto> stations);

	/** 충전소들의 기존 충전기 삭제 (다른 구군에서 옮겨 온 충전소) */
	int deleteChargers(@Param("statIds") Collection<String> statIds);

	int insertChargers(@Param("chargers") List<ChargerRow> chargers);

	int saveCollectLog(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode,
			@Param("stationCount") int stationCount);

	/* ---------- 조회 ---------- */

	/** 구군 충전소 (충전기 목록 포함) */
	List<ChargerStationDto> listStations(@Param("sidoCode") String sidoCode, @Param("gugunCode") String gugunCode);

	/** 여행계획 여행지들이 있는 구군 (code = 시도, name = 구군 코드) */
	List<RegionDto> listPlanRegions(int planId);

	/** 여행지마다 반경 radius(m) 안 충전소 가까운 순 perPlace 곳 (충전 가능한 곳 먼저) */
	List<RouteChargerDto> findNearPlan(@Param("planId") int planId, @Param("radius") int radius, @Param("perPlace") int perPlace,
			@Param("dLat") double dLat, @Param("dLng") double dLng);
}
