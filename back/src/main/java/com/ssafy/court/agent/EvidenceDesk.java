package com.ssafy.court.agent;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.algorithm.RankFusion;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.legal.GiftEvidence;
import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.service.PrecedentService;
import com.ssafy.court.service.TrialRecordService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 변론 근거 준비 (RAG) - 재판마다 한 번, 양측 변호사에게 똑같이 줄 법령 · 판례를 고릅니다 (NF01).
 *
 * <pre>
 * 1. 쟁점 추출에서 함께 받은 법률 용어 + 사건 요약 + 양측 진술로 법령을 검색 (하이브리드, 질의별 순위를 RRF 로 합침)
 * 2. 비슷한 판례 검색 (TF-IDF)
 * 3. 후보 가운데 이 다툼에 실제로 들어맞는 것만 AI 가 고르고 쉬운 말로 풂
 * </pre>
 *
 * 검색을 AI 의 선택(Tool)에만 맡겼을 때는 실제 재판에서 한 번도 부르지 않았고(변론 6개 중 0개),
 * 검색 결과를 그대로 주면 탕수육 다툼에 "물건 빌려 쓰기" 조문을 갖다 붙였습니다. 그래서 검색은 항상 하고, 고르는 단계를 둡니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class EvidenceDesk {

	/** laws: ref, title, chapter, content, url, plain · precedents: caseNo, caseId, title, ruling, orderText, plain */
	public record Evidence(List<Map<String, Object>> laws, List<Map<String, Object>> precedents) {
		public static final Evidence NONE = new Evidence(List.of(), List.of());
	}

	private static final int LAW_CANDIDATES = 8;

	private final CaseDao caseDao;
	private final TrialRecordService recordService;
	private final IssueExtractor issueExtractor;
	private final LegalSearchService legalSearch;
	private final PrecedentService precedentService;
	private final AiGateway ai;
	private final Prompts prompts;

	@Value("${court.ai.lawyer-model:}")
	private String model = "";

	/** 저장해 둔 근거가 있으면 그대로, 없으면 찾아서 저장합니다. AI 가 꺼져 있으면 근거 없이 진행하고 다음 라운드에 다시 찾습니다. */
	public Evidence of(TrialCase c) {
		Evidence saved = read(caseDao.findEvidence(c.getCaseId()));
		if (saved != null) return saved;
		try {
			List<String> p = recordService.statementLines(c.getCaseId(), "P"), d = recordService.statementLines(c.getCaseId(), "D");
			String facts = c.getTitle() + " " + c.getSummary() + " " + plainText(p) + " " + plainText(d);
			boolean gift = GiftEvidence.matches(facts);
			List<Map<String, Object>> idea = legalSearch.ideaEvidence(facts);
			if (!gift && idea.isEmpty() && !ai.isAvailable()) return Evidence.NONE;
			Evidence found = gift ? new Evidence(GiftEvidence.laws(), List.of(GiftEvidence.RULING))
					: !idea.isEmpty() ? new Evidence(idea, List.of())
					: select(c, lawCandidates(c, p, d), precedentCandidates(c));
			caseDao.saveEvidence(c.getCaseId(), JsonUtil.write(found));
			log.info("[변론 근거] 사건 {} 법령 {} · 판례 {}", c.getCaseNo(), refs(found.laws(), "ref"), refs(found.precedents(), "caseNo"));
			return found;
		} catch (RuntimeException e) {
			log.warn("[변론 근거] 사건 {} 근거를 준비하지 못해 근거 없이 변론합니다: {}", c.getCaseNo(), e.getMessage());
			return Evidence.NONE;
		}
	}

	private List<Map<String, Object>> lawCandidates(TrialCase c, List<String> p, List<String> d) {
		List<String> queries = new ArrayList<>();
		queries.add(c.getTitle() + " " + (c.getSummary() == null ? "" : c.getSummary()));
		queries.add(plainText(p) + " " + plainText(d));
		issueExtractor.extract(c.getCaseId(), Map.of("원고", p, "피고", d)).stream().map(IssueExtractor.Issue::lawQuery)
				.filter(q -> q != null && !q.isBlank()).distinct().forEach(queries::add);

		Map<String, Map<String, Object>> byRef = new LinkedHashMap<>();
		Map<String, Long> ids = new LinkedHashMap<>();
		List<List<Long>> rankings = new ArrayList<>();
		for (String q : queries) {
			List<Long> ranking = new ArrayList<>();
			for (LegalSearchService.Hit hit : legalSearch.search(q, LAW_CANDIDATES, LegalSearchService.Mode.HYBRID).hits()) {
				Map<String, Object> law = LegalSearchService.view(hit, 400);
				String ref = String.valueOf(law.get("ref"));
				byRef.putIfAbsent(ref, law);
				ranking.add(ids.computeIfAbsent(ref, r -> (long) ids.size()));
			}
			rankings.add(ranking);
		}
		List<String> order = List.copyOf(ids.keySet());
		return RankFusion.rrf(rankings, 60).stream().limit(LAW_CANDIDATES).map(f -> byRef.get(order.get((int) f.id()))).toList();
	}

	private List<Map<String, Object>> precedentCandidates(TrialCase c) {
		return precedentService.search(c.getTitle() + " " + c.getSummary(), c.getCategory(), 3, c.getCaseId());
	}

	private Evidence select(TrialCase c, List<Map<String, Object>> laws, List<Map<String, Object>> precedents) {
		if (laws.isEmpty() && precedents.isEmpty()) return Evidence.NONE;
		String user = "사건: " + c.getTitle() + " - " + c.getSummary()
				+ "\n\n원고 진술서:\n" + String.join("\n", recordService.statementLines(c.getCaseId(), "P"))
				+ "\n\n피고 진술서:\n" + String.join("\n", recordService.statementLines(c.getCaseId(), "D"))
				+ "\n\n법령 후보:\n" + JsonUtil.write(laws.stream().map(l -> pick(l, "ref", "title", "chapter", "content")).toList())
				+ "\n\n판례 후보:\n" + JsonUtil.write(precedents.stream().map(p -> pick(p, "caseNo", "title", "summary", "ruling", "orderText")).toList());
		String answer = ai.call("EVIDENCE", c.getCaseId(), client -> client.prompt().system(prompts.get("evidence")).user(user)
				.options(AiGateway.options(model, 0.0, 600)).call().content());
		JsonNode n;
		try {
			n = JsonUtil.tree(answer);
		} catch (IllegalArgumentException e) {
			throw new AiException("근거 선택 결과를 읽지 못했습니다.", e);
		}
		return new Evidence(chosen(n.path("laws"), "ref", laws, 3), chosen(n.path("precedents"), "caseNo", precedents, 2));
	}

	/** AI 가 고른 이름이 후보에 실제로 있는 것만 남깁니다. */
	static List<Map<String, Object>> chosen(JsonNode picks, String key, List<Map<String, Object>> candidates, int max) {
		List<Map<String, Object>> out = new ArrayList<>();
		for (JsonNode pick : picks) {
			String name = pick.path(key).asText("").strip();
			candidates.stream().filter(x -> name.equals(x.get(key))).findFirst().filter(x -> out.stream().noneMatch(o -> name.equals(o.get(key))))
					.ifPresent(x -> {
						Map<String, Object> m = new LinkedHashMap<>(x);
						m.put("plain", pick.path("plain").asText(""));
						out.add(m);
					});
			if (out.size() == max) break;
		}
		return out;
	}

	private static Evidence read(String json) {
		if (json == null || json.isBlank()) return null;
		try {
			return JsonUtil.read(json, Evidence.class);
		} catch (IllegalArgumentException e) {
			return null;
		}
	}

	static Map<String, Object> pick(Map<String, Object> from, String... keys) {
		Map<String, Object> m = new LinkedHashMap<>();
		for (String k : keys) if (from.get(k) != null) m.put(k, from.get(k));
		return m;
	}

	private static String plainText(List<String> lines) {
		return String.join(" ", lines.stream().filter(l -> l.startsWith("[")).map(l -> l.substring(l.indexOf(']') + 1).strip()).toList());
	}

	private static List<Object> refs(List<Map<String, Object>> list, String key) {
		return list.stream().map(m -> m.get(key)).toList();
	}
}
