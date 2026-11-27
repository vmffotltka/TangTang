package com.ssafy.enjoytrip.model.service;

import java.util.List;

import com.ssafy.enjoytrip.model.dto.ChargerStationDto;
import com.ssafy.enjoytrip.model.dto.RouteChargerDto;

public interface ChargerService {

	/** 여행지 주변 충전소를 찾는 반경 (m) */
	int ROUTE_RADIUS = 2000;
	/** 여행지마다 보여줄 충전소 수 */
	int ROUTE_PER_PLACE = 3;

	/** 시군구의 전기차 충전소 (충전기 상태 포함), 충전 가능한 곳이 많은 순 */
	List<ChargerStationDto> listStations(String sidoCode, String gugunCode);

	/** 내 여행계획의 여행지마다 반경 2km 안 충전소 (관광경로상의 전기차 충전소) */
	List<RouteChargerDto> listRouteChargers(int planId, String memberId);
}
