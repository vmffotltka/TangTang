package com.ssafy.court.controller;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.court.common.ApiException;
import com.ssafy.court.legal.LegalSearchService;

import lombok.RequiredArgsConstructor;

/** 법령 근거 검색 (RAG Retrieval) - 상담실 · 판례 화면의 "관련 법령", 검색 방식 비교 */
@RestController
@RequiredArgsConstructor
public class LegalController {

	private final LegalSearchService search;

	/**
	 * mode: hybrid(기본, TF-IDF + 임베딩 RRF) / sparse(키워드만) / dense(임베딩만).
	 * 관련도 문턱을 넘은 조문만 돌려주므로 결과가 비어 있을 수 있습니다.
	 * strict=true 는 키워드와 의미 검색 양쪽에 걸린 조문만 (상담실 패널 - AI 가 다시 고르지 않는 곳).
	 */
	@GetMapping("/api/legal/search")
	public Map<String, Object> search(@RequestParam String q, @RequestParam(defaultValue = "5") int k,
			@RequestParam(defaultValue = "hybrid") String mode, @RequestParam(defaultValue = "false") boolean strict) {
		if (q.isBlank() || q.length() > 300) throw ApiException.badRequest("검색어는 1~300자로 입력하세요.");
		LegalSearchService.Mode m;
		try {
			m = LegalSearchService.Mode.valueOf(mode.toUpperCase());
		} catch (IllegalArgumentException e) {
			throw ApiException.badRequest("mode 는 hybrid, sparse, dense 중 하나입니다.");
		}
		LegalSearchService.Result r = search.search(q, Math.max(1, Math.min(k, 10)), m, strict);
		Map<String, Object> body = new LinkedHashMap<>();
		body.put("query", q);
		body.put("mode", r.mode());
		List<Map<String, Object>> items = r.hits().stream().map(h -> LegalSearchService.view(h, 600)).toList();
		body.put("items", items);
		body.put("source", r.mode().contains("ARCHIVE") ? "국가법령정보센터 · mosshoon/korean-laws (2025.08 가공, CC BY 4.0) · 원문에서 현행 여부 확인" : "국가법령정보센터 (법제처 국가법령정보 공동활용 Open API)");
		return body;
	}

	@GetMapping("/api/legal/status")
	public Map<String, Object> status() {
		return search.status();
	}
}
