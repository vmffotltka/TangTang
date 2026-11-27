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
		List<String> ids = aiService.select(preferences, context, size);
		boolean aiUsed = ids.size() == size;
		Map<String, Candidate> byId = context.stream().collect(Collectors.toMap(Candidate::contentId, Function.identity()));
		List<Candidate> selected = new ArrayList<>(aiUsed ? ids.stream().map(byId::get).toList() : context.subList(0, size));
		List<String> selectedIds = selected.stream().map(Candidate::contentId).toList();
		List<Candidate> alternatives = pool.stream().filter(c -> !selectedIds.contains(c.contentId()) && WorldcupPreferences.score(c, preferences) > 0).limit(4).toList();
		Collections.shuffle(selected);
		String notice = aiUsed ? "AI가 저장된 관광지의 소개와 취향을 비교해 " + size + "곳을 골랐어요." : "AI 추천을 받지 못해 저장된 관광지의 취향 검색어 일치 순으로 " + size + "곳을 골랐어요.";
		return new Selection(List.copyOf(selected), alternatives, aiUsed, pool.size(), notice);
	}
}
