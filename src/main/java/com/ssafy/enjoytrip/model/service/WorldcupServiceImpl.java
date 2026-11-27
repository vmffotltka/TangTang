package com.ssafy.enjoytrip.model.service;

import java.time.Instant;

import org.springframework.stereotype.Service;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class WorldcupServiceImpl implements WorldcupService {

	private final WorldcupCandidateService candidateService;
	private final WorldcupAiService aiService;

	@Override
	public WorldcupTournament start(StartRequest request) {
		if (request == null) throw ServiceException.badRequest("취향을 선택해주세요.");
		int size = request.size() == null ? 16 : request.size();
		if (size != 16 && size != 32) throw ServiceException.badRequest("16강 또는 32강을 선택해주세요.");
		var preferences = WorldcupPreferences.parse(request.preferences());
		return new WorldcupTournament(preferences, candidateService.find(preferences, request.sidoCode(), size));
	}

	@Override
	public Report report(WorldcupTournament tournament) {
		synchronized (tournament) {
			if (tournament.report() != null) return tournament.report();
			var standings = tournament.standings();
			var traits = tournament.traits();
			var narrative = aiService.describe(tournament.preferences(), tournament.matches(), traits);
			String notice = tournament.selection().notice() + (narrative.aiUsed() ? " 취향 해석은 AI가 고른 기록을 보고 썼어요." : " 취향 해석은 고른 기록으로 정리했어요.");
			Report report = new Report(tournament.id(), Instant.now().toString(), standings.size(), tournament.preferences(), standings.getFirst().candidate(), standings, tournament.selection().alternatives(), tournament.matches(), traits, narrative.headline(), narrative.summary(), narrative.aiUsed(), tournament.selection().aiUsed(), notice, tournament.bracket());
			tournament.report(report);
			return report;
		}
	}
}
