package com.ssafy.enjoytrip.model.dto;

import java.util.ArrayList;
import java.util.List;

import lombok.Data;

/** 전기차 충전소 (충전기 여러 대를 충전소 단위로 묶음) - F114 */
@Data
public class ChargerStationDto {

	private String statId;
	private String statNm;
	private String addr;
	private String location;
	private double lat;
	private double lng;
	private String useTime;
	private String busiNm;
	private String busiCall;
	private boolean parkingFree;
	private String limitDetail;
	private final List<Charger> chargers = new ArrayList<>();

	/** 충전기 한 대 (statUpdDt: 저장할 때는 API 원본 'yyyyMMddHHmmss', 조회하면 'yyyy-MM-dd HH:mm') */
	public record Charger(String chgerId, String type, String typeName, String stat, String statName,
			String output, String statUpdDt) {
	}

	/** 지금 충전할 수 있는(충전대기) 충전기 수 */
	public long getAvailable() {
		return chargers.stream().filter(c -> "2".equals(c.stat())).count();
	}

	public int getTotal() {
		return chargers.size();
	}
}
