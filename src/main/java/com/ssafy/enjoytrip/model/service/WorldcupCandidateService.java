package com.ssafy.enjoytrip.model.service;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.RegionDao;
import com.ssafy.enjoytrip.model.dao.WorldcupDao;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.*;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class WorldcupCandidateService {

	private final WorldcupDao worldcupDao;
	private final RegionDao regionDao;
	private final WorldcupAiService aiService;

	public Selection find(List<Preference> preferences, String sidoCode, int size) {
		String region = sidoCode == null ? "" : sidoCode.trim();
		if (!region.isEmpty() && (!region.matches("\\d{2}") || !regionDao.existsSido(region))) throw ServiceException.badRequest("여행 지역을 다시 선택해주세요.");
		boolean includeShopping = preferences.stream().anyMatch(p -> "shopping".equals(p.value()));
		List<Candidate> pool = worldcupDao.searchCandidates(region, WorldcupPreferences.keywords(preferences), 160, includeShopping).stream()
				.map(WorldcupPreferences::candidate).sorted(Comparator.comparingInt((Candidate c) -> WorldcupPreferences.score(c, preferences)).reversed()).toList();
		if (pool.size() < size) throw new ServiceException(422, "이 지역에 저장된 관광지가 " + size + "곳보다 적어요. 전국 또는 다른 지역" + (size == 32 ? ", 16강" : "") + "을 선택해주세요.");
		List<Candidate> context = pool.stream().limit(size * 2L).toList();
		Map<String, Candidate> byId = context.stream().collect(Collectors.toMap(Candidate::contentId, Function.identity()));
		// AI 응답은 검색 결과(context)에 있는 서로 다른 ID만 남긴 상태로 옵니다. 그래도 한 번 더 확인합니다.
		List<String> aiIds = aiService.select(preferences, context, size).stream().filter(byId::containsKey).distinct().limit(size).toList();
		boolean aiUsed = aiIds.size() * 2 >= size;
		List<Candidate> selected = new ArrayList<>(aiUsed ? aiIds.stream().map(byId::get).toList() : List.of());
		// 모자란 자리는 취향 검색어 일치 순으로 채웁니다.
		context.stream().filter(c -> !selected.contains(c)).limit(size - selected.size()).forEach(selected::add);
		int filled = aiUsed ? size - aiIds.size() : size;
		List<String> selectedIds = selected.stream().map(Candidate::contentId).toList();
		List<Candidate> alternatives = pool.stream().filter(c -> !selectedIds.contains(c.contentId()) && WorldcupPreferences.score(c, preferences) > 0).limit(4).toList();
		Collections.shuffle(selected);
		return new Selection(List.copyOf(selected), alternatives, aiUsed, pool.size(), notice(size, aiUsed, filled));
	}

	private static String notice(int size, boolean aiUsed, int filled) {
		if (!aiUsed) return "AI 추천을 받지 못해 저장된 관광지의 취향 검색어 일치 순으로 " + size + "곳을 골랐어요.";
		if (filled == 0) return "AI가 저장된 관광지의 소개와 취향을 비교해 " + size + "곳을 골랐어요.";
		return "AI가 저장된 관광지의 소개와 취향을 비교해 " + (size - filled) + "곳을 골랐고, 나머지 " + filled + "곳은 취향 검색어 일치 순으로 채웠어요.";
	}
}
