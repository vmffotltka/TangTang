package com.ssafy.enjoytrip.model.dto;

/** AI 안내문과 실제 응답 근거로 사용한 Tool 결과입니다. */
public record AiTripResponseDto(String answer, AiTripResourceDto resource) {
}
