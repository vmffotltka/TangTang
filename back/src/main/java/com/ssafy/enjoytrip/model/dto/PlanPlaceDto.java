package com.ssafy.enjoytrip.model.dto;

import lombok.Data;

/** 여행계획의 여행지 { contentId, title, addr, image, lat, lng, day } - 목록 순서가 동선 */
@Data
public class PlanPlaceDto {

	private String contentId;
	private String title;
	private String addr = "";
	private String image = "";
	private double lat;
	private double lng;
	private int day = 1;

	public void setAddr(String addr) {
		this.addr = addr == null ? "" : addr;
	}

	public void setImage(String image) {
		this.image = image == null ? "" : image;
	}
}
