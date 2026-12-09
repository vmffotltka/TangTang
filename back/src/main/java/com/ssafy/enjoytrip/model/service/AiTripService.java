package com.ssafy.enjoytrip.model.service;

import com.ssafy.enjoytrip.model.dto.AiTripRequestDto;
import com.ssafy.enjoytrip.model.dto.AiTripResponseDto;

public interface AiTripService {

	AiTripResponseDto guide(AiTripRequestDto request);
}
