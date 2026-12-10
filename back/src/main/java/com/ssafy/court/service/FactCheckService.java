package com.ssafy.court.service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Service;

import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.external.KosisClient;
import com.ssafy.court.external.WebSearchClient;

import lombok.RequiredArgsConstructor;

/** 판사 사실 확인 Tool 의 실제 동작 (webSearch, getPublicStats, getCategoryStats) */
@Service
@RequiredArgsConstructor
public class FactCheckService {

	private final WebSearchClient webSearchClient;
	private final KosisClient kosisClient;
	private final VerdictDao verdictDao;

	public Map<String, Object> webSearch(String query) {
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("query", query);
		if (!webSearchClient.isConfigured()) {
			m.put("note", "검색 API 키가 설정되지 않아 외부 검색을 하지 않았습니다. 검색 결과를 인용하지 마세요.");
			m.put("results", List.of());
		} else {
			m.put("results", webSearchClient.search(query, 3));
		}
		return m;
	}

	public Map<String, Object> publicStats(String keyword) {
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("keyword", keyword);
		if (!kosisClient.isConfigured()) {
			m.put("note", "KOSIS API 키가 설정되지 않아 공공 통계를 조회하지 않았습니다. 통계 수치를 지어내지 마세요.");
			m.put("tables", List.of());
		} else {
			m.put("tables", kosisClient.search(keyword, 2).stream().map(KosisClient::toMap).toList());
		}
		return m;
	}

	/** 같은 카테고리 과거 사건의 AI 판결 · 배심원 다수결 분포 (이번 사건 투표는 제외 - 독립 판단) */
	public Map<String, Object> categoryStats(String category, long excludeCaseId) {
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("category", category);
		m.put("aiRulings", toCounts(verdictDao.categoryRulings(category, excludeCaseId)));
		m.put("juryMajority", toCounts(verdictDao.categoryJury(category, excludeCaseId)));
		m.put("legend", "P=원고 승, D=피고 승, SETTLE=화해 권고");
		return m;
	}

	private static Map<String, Long> toCounts(List<Map<String, Object>> rows) {
		Map<String, Long> counts = new LinkedHashMap<>();
		for (Map<String, Object> r : rows) counts.put(String.valueOf(r.get("ruling")), ((Number) r.get("cnt")).longValue());
		return counts;
	}
}
