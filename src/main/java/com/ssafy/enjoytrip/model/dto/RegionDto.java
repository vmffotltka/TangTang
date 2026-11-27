package com.ssafy.enjoytrip.model.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/** 시도 / 구군 (프론트 fillSelect 형식 { code, name }) */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class RegionDto {

	private String code;
	private String name;
}
