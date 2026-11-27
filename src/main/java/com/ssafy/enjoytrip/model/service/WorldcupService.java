package com.ssafy.enjoytrip.model.service;

import com.ssafy.enjoytrip.model.dto.WorldcupDto.Report;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.StartRequest;

public interface WorldcupService {

	WorldcupTournament start(StartRequest request);

	Report report(WorldcupTournament tournament);
}
