package com.ssafy.court.service;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.algorithm.KoreanTokenizer;
import com.ssafy.court.algorithm.TfIdf;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.PrecedentDao;
import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.domain.Verdict;

import lombok.RequiredArgsConstructor;

/**
 * 유사 판례 검색 (F15, searchPrecedents Tool) - 알고리즘 #3 TF-IDF + 코사인 + 최소 힙.
 * 벡터는 랭킹 정산 Job 이 rebuild() 로 다시 만들고, 검색은 같은 카테고리 후보만 읽어 상위 k건을 고릅니다.
 */
@Service
@RequiredArgsConstructor
public class PrecedentService {

	private final PrecedentDao precedentDao;
	private final CaseDao caseDao;
	private final VerdictDao verdictDao;

	/** 판례 벡터 전체 재생성 - 반환: 벡터 수 */
	@Transactional
	public int rebuild() {
		List<Map<String, Object>> docs = precedentDao.findDocuments();
		Map<Long, List<String>> tokens = new LinkedHashMap<>();
		Map<Long, String> categories = new HashMap<>();
		for (Map<String, Object> d : docs) {
			long id = ((Number) d.get("caseId")).longValue();
			tokens.put(id, KoreanTokenizer.tokenize((String) d.get("text")));
			categories.put(id, (String) d.get("category"));
		}
		Map<String, Double> idf = TfIdf.inverseDocumentFrequency(tokens.values());
		precedentDao.clearIdf();
		idf.forEach(precedentDao::insertIdf);
		tokens.forEach((id, list) -> {
			Map<String, Double> v = TfIdf.vectorize(list, idf, 1);
			precedentDao.upsertVector(id, categories.get(id), JsonUtil.write(v), TfIdf.norm(v));
		});
		return tokens.size();
	}

	public List<Map<String, Object>> search(String query, String category, int k, Long excludeCaseId) {
		Map<String, Double> idf = new HashMap<>();
		for (Map<String, Object> row : precedentDao.findIdf()) {
			idf.put((String) row.get("term"), ((Number) row.get("idf")).doubleValue());
		}
		double maxIdf = idf.values().stream().mapToDouble(Double::doubleValue).max().orElse(1);
		Map<String, Double> q = TfIdf.vectorize(KoreanTokenizer.tokenize(query), idf, maxIdf);

		List<TfIdf.Doc> candidates = new ArrayList<>();
		for (Map<String, Object> row : precedentDao.findVectors(category)) {
			long id = ((Number) row.get("caseId")).longValue();
			if (Objects.equals(id, excludeCaseId)) continue;
			candidates.add(new TfIdf.Doc(id, JsonUtil.readWeights((String) row.get("json")), ((Number) row.get("norm")).doubleValue()));
		}
		List<Map<String, Object>> result = new ArrayList<>();
		for (TfIdf.Scored s : TfIdf.topK(q, candidates, k, 0.0)) {
			TrialCase c = caseDao.findById(s.id());
			if (c == null) continue;
			Verdict v = verdictDao.find(s.id(), 1);
			Map<String, Object> m = new LinkedHashMap<>();
			m.put("caseId", c.getCaseId());
			m.put("caseNo", c.getCaseNo());
			m.put("title", c.getTitle());
			m.put("category", c.getCategory());
			m.put("summary", c.getSummary());
			m.put("ruling", v == null ? null : v.getRuling());
			m.put("orderText", v == null ? null : v.getOrderText());
			m.put("juryResult", v == null ? null : v.getJuryResult());
			m.put("similarity", Math.round(s.score() * 1000) / 1000.0);
			result.add(m);
		}
		return result;
	}
}
