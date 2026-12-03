package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDateTime;
import java.util.List;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonInclude;

import lombok.Data;

/**
 * 관광지 - JSON 필드 이름은 프론트(frontend/src/api/attractions.js)가 쓰는 이름과 같습니다.
 * { contentId, contentTypeId, title, addr, zipcode, tel, image, lat, lng, dist } (+ 상세: overview, homepage, images)
 */
@Data
@JsonInclude(JsonInclude.Include.NON_ABSENT)
public class AttractionDto {

	private String contentId;
	private String contentTypeId;
	private String title;
	private String addr = "";
	private String zipcode = "";
	private String tel = "";
	private String image = "";
	private double lat;
	private double lng;
	@JsonInclude(JsonInclude.Include.ALWAYS)
	private Double dist; // 위치 기반 조회일 때 중심에서의 거리(m), 아니면 null

	// 상세보기
	private String overview;
	private String homepage;
	private List<String> images;

	// DB 저장용 (JSON 에는 내보내지 않음 - transient 필드는 Jackson 이 어노테이션을 보지 않으므로 쓰지 않음)
	@JsonIgnore
	private String sidoCode;
	@JsonIgnore
	private String gugunCode;
	@JsonIgnore
	private String source; // TOUR_API | ADMIN
	@JsonIgnore
	private String memberId;
	@JsonIgnore
	private LocalDateTime detailUpdatedAt; // 소개·사진을 TourAPI 에서 받은 시각 (null = 아직)

	public AttractionDto copy() {
		AttractionDto a = new AttractionDto();
		a.contentId = contentId;
		a.contentTypeId = contentTypeId;
		a.title = title;
		a.addr = addr;
		a.zipcode = zipcode;
		a.tel = tel;
		a.image = image;
		a.lat = lat;
		a.lng = lng;
		a.dist = dist;
		a.overview = overview;
		a.homepage = homepage;
		a.images = images;
		a.sidoCode = sidoCode;
		a.gugunCode = gugunCode;
		a.source = source;
		a.memberId = memberId;
		a.detailUpdatedAt = detailUpdatedAt;
		return a;
	}

	public void setAddr(String addr) {
		this.addr = addr == null ? "" : addr;
	}

	public void setZipcode(String zipcode) {
		this.zipcode = zipcode == null ? "" : zipcode;
	}

	public void setTel(String tel) {
		this.tel = tel == null ? "" : tel;
	}

	public void setImage(String image) {
		this.image = image == null ? "" : image;
	}
}
