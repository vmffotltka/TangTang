package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import lombok.Data;

/**
 * 여행계획 (trip_plan + 여행지 목록) - JSON 필드 이름은 Vue 화면(PlanView.vue)이 쓰는 이름과 같습니다.
 * { id, title, startDate, endDate, budget, memo, places, totalDistance, writer, createdAt, updatedAt }
 */
@Data
public class PlanDto {

	private Integer id;
	private String title;
	private String startDate; // YYYY-MM-DD
	private String endDate;
	private int budget;
	private String memo = "";
	private List<PlanPlaceDto> places = new ArrayList<>();
	private int totalDistance;
	private String writer;
	private LocalDateTime createdAt; // JSON 은 ISO-8601 (프론트에서 문자열 비교로 정렬)
	private LocalDateTime updatedAt;

	public void setMemo(String memo) {
		this.memo = memo == null ? "" : memo;
	}

	public void setPlaces(List<PlanPlaceDto> places) {
		this.places = places == null ? new ArrayList<>() : places;
	}
}
