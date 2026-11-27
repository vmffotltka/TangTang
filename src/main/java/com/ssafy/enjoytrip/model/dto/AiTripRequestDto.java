package com.ssafy.enjoytrip.model.dto;

/** AI 여행 안내 요청 - contentId로 관광지를 조회하고 question을 최종 응답에 반영합니다. */
public record AiTripRequestDto(String contentId, String question) {
}
