package com.ssafy.enjoytrip.model.dto;

import java.util.List;

import com.fasterxml.jackson.annotation.JsonProperty;

/**
 * 관광지 조회 결과 - 프론트 fetchAttractionPages() 와 같은 모양
 * isTruncated: 최대 건수 제한에 걸려 일부만 보냄, skipped: 좌표 오류로 뺀 건수
 */
public record AttractionPage(List<AttractionDto> items, int totalCount,
		@JsonProperty("isTruncated") boolean isTruncated, int skipped) {
}
