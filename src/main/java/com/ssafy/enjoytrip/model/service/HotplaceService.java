package com.ssafy.enjoytrip.model.service;

import java.util.List;

import com.ssafy.enjoytrip.model.dto.HotplaceDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;

public interface HotplaceService {

	List<String> TYPES = List.of("관광지", "문화시설", "행사/공연/축제", "레포츠", "숙박", "쇼핑", "음식점", "기타");
	long MAX_PHOTO_BYTES = 5 * 1024 * 1024;

	/** 사진 주소 접두어 (컨텍스트 경로 뒤) - MvcConfigurer 의 리소스 핸들러와 같아야 함 */
	String IMAGE_PATH = "/hotplace/image/";

	List<HotplaceDto> listHotplace(String contextPath);

	/** 핫플 등록 - 사진 파일 저장 후 DB 저장 (DB 저장이 rollback 되면 사진도 삭제) */
	HotplaceDto registHotplace(HotplaceDto hotplace, byte[] photo, String contextPath);

	void deleteHotplace(int hotplaceId, MemberDto user);
}
