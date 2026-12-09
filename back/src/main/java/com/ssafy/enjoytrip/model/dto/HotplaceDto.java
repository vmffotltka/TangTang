package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDateTime;

import com.fasterxml.jackson.annotation.JsonIgnore;

import lombok.Data;

/**
 * 핫플레이스 - JSON 필드 이름은 Vue 화면(HotplaceView.vue)이 쓰는 이름과 같습니다.
 * { id, name, visitDate, type, desc, image, lat, lng, roadAddr, jibunAddr, writer, writerName, createdAt }
 * image 는 사진 주소 (/hotplace/image/파일이름), imageFile 은 DB 에 저장하는 파일 이름
 */
@Data
public class HotplaceDto {

	private int id;
	private String name;
	private String visitDate; // YYYY-MM-DD
	private String type;
	private String desc;
	@JsonIgnore
	private String imageFile;
	private String image;
	private double lat;
	private double lng;
	private String roadAddr = "";
	private String jibunAddr = "";
	private String writer;
	private String writerName;
	private LocalDateTime createdAt; // JSON 은 ISO-8601 (프론트에서 문자열 비교로 정렬)

	public void setRoadAddr(String roadAddr) {
		this.roadAddr = roadAddr == null ? "" : roadAddr;
	}

	public void setJibunAddr(String jibunAddr) {
		this.jibunAddr = jibunAddr == null ? "" : jibunAddr;
	}
}
