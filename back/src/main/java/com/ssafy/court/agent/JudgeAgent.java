package com.ssafy.court.agent;

import java.util.ArrayList;
import java.util.Collection;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.domain.Verdict;
import com.ssafy.court.legal.LegalCitations;
import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.planner.JudgePlanner.Plan;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * AI 판사 에이전트 (F13) - Planner 가 모은 Tool 결과만 담은 프롬프트로 판결문(JSON)을 받습니다.
 * 이번 사건의 배심원 투표는 주지 않아 민심과 독립된 판단이 됩니다. temperature 를 낮춰 일관성을 높입니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class JudgeAgent {

	public record Judgement(String ruling, String orderText, String reasonJson, String penalty, List<String> citedPrecedents,
			String publicStatsJson, boolean aiUsed, List<Map<String, Object>> citedLaws) {
	}

	private final AiGateway ai;
	private final Prompts prompts;
	private final LegalSearchService legalSearch;

	@Value("${court.ai.judge-temperature:0.2}")
	private double temperature;

	/** 판결문 모델 - 비우면 기본 모델 */
	@Value("${court.ai.judge-model:}")
	private String model = "";

	/** 판결 검사 - 이유(reasons)만 따로 읽혀 누구 손을 들어주는지 묻고, ruling 과 다르면 다시 씁니다. */
	@Value("${court.ai.judge-check:false}")
	private boolean rulingCheck;

	/** 판결 검사 모델 - 비우면 기본 모델 */
	@Value("${court.ai.judge-check-model:}")
	private String checkModel = "";

	public Judgement judge(TrialCase c, Plan plan, Verdict firstInstance) {
		String appealNote = firstInstance == null ? "" : "\n이 사건은 항소심(2심)입니다. 1심 판결문을 참고하되 그대로 따를 필요는 없습니다. 1심 판결문: "
				+ JsonUtil.write(Map.of("ruling", alias(firstInstance.getRuling(), plan.aliases()), "orderText", anonymize(firstInstance.getOrderText(), plan.aliases()),
						"reason", anonymize(firstInstance.getReason(), plan.aliases())));
		String system = prompts.render("judge", Map.of("appealNote", appealNote));
		String base = "[Tool 결과]\n" + JsonUtil.write(plan.toolResults());
		String feedback = "";
		for (int attempt = 0; attempt < 3; attempt++) { // NF05 재생성
			String user = base + feedback;
			try {
				String answer = ai.call("JUDGE", c.getCaseId(), client -> client.prompt().system(system).user(user)
						.options(AiGateway.options(model, temperature, 1200)).call().content());
				Judgement j = parse(answer, plan);
				if (rulingCheck) checkReasons(c, answer);
				if (!TextSafety.isToxic(j.orderText() + j.reasonJson() + j.penalty())) return j;
				log.warn("[판결] 유해 표현 감지 - 재생성");
			} catch (WrongDuty e) {
				// 이긴 쪽에게 의무를 지운 판결 - 작은 모델이 A · B 를 헷갈린 것이라 지적을 붙여 다시 씁니다.
				log.warn("[판결] 사건 {} - {} 다시 씁니다", c.getCaseNo(), e.getMessage());
				feedback = "\n\n[직전 답의 문제] " + e.getMessage() + " 이유(reasons)를 다시 읽고, 이긴 사람이 ruling 이 되고 주문 · 미션은 진 사람이 하도록 고쳐 쓰세요.";
			} catch (AiException | IllegalArgumentException e) {
				log.info("[판결] AI 판결 실패: {}", e.getMessage());
				if (e instanceof AiException) throw e; // 배치가 휴정 처리 후 재시도
			}
		}
		throw new AiException("판결문 형식이 올바르지 않거나 유해 표현이 반복되었습니다.");
	}

	private static final java.util.regex.Pattern SUBJECT = java.util.regex.Pattern.compile("(원고|피고)\\s*(?:는|가|이|은)");

	/**
	 * 탕탕 미션은 진 쪽이 합니다. 주어(원고는/피고가)가 이긴 쪽이면 모델이 A · B 를 뒤집은 것이라 원고 · 피고를 맞바꿉니다.
	 * (gpt-4o-mini 판사로 돌린 우산 사건에서 원고 승소인데 "원고는 피고에게 우산을 반납하기"가 나온 일이 있었습니다.)
	 */
	static String missionFor(String ruling, String mission) {
		if (mission == null || !List.of("P", "D").contains(ruling)) return mission;
		java.util.regex.Matcher m = SUBJECT.matcher(mission);
		if (!m.find()) return mission;
		String winner = "P".equals(ruling) ? "원고" : "피고";
		if (!m.group(1).equals(winner)) return mission;
		return mission.replace("원고", "\u0000").replace("피고", "원고").replace("\u0000", "피고");
	}

	/** 이긴 쪽에게 의무를 지운 판결 */
	static final class WrongDuty extends IllegalArgumentException {
		WrongDuty(String message) {
			super(message);
		}
	}

	/**
	 * 주문을 먼저 쓰고 그 주문에서 할 일이 있는 사람(duty)을 적게 한 뒤, ruling 과 같은 사람이면 모순으로 봅니다.
	 * 같은 사건 3개를 gpt-4o-mini 판사로 돌렸을 때 3건 모두 이긴 쪽과 주문의 의무자가 엇갈렸습니다.
	 */
	static void checkDuty(String rulingAlias, String duty) {
		String d = duty == null ? "" : duty.strip().toUpperCase();
		if (!List.of("A", "B").contains(rulingAlias) || !List.of("A", "B").contains(d)) return;
		if (d.equals(rulingAlias))
			throw new WrongDuty("ruling 이 " + rulingAlias + "(이긴 사람)인데 주문 · 미션에서 할 일이 있는 사람(duty)도 " + d + " 였습니다.");
	}

	private static final String CHECK_SYSTEM = """
			당신은 판결문 검토자입니다. 아래는 판결 이유(reasons)만 뽑은 것입니다. 당사자는 A, B 로만 적혀 있습니다.
			이유의 판단들을 종합하면 누구의 요구가 받아들여져야 한다고 말하고 있는지 고르세요.
			이유가 양쪽 책임을 비슷하게 나누거나 서로 양보하라고 하면 SETTLE 입니다.
			JSON 만 답하세요: {"favored":"A 또는 B 또는 SETTLE"}""";

	/**
	 * 판결 검사 (court.ai.judge-check) - 이유는 원고 손을 들어주는데 ruling · 주문이 함께 피고 쪽으로 뒤집힌 판결은
	 * checkDuty 로 잡히지 않습니다 (gpt-4.1 판사로 돌린 반반 피자 사건). 이유만 따로 읽혀 방향을 묻고, 다르면 다시 씁니다.
	 * 검사 호출이 실패하면 판결을 막지 않습니다.
	 */
	private void checkReasons(TrialCase c, String answer) {
		JsonNode n = JsonUtil.tree(answer);
		String ruling = n.path("ruling").asText("").strip().toUpperCase();
		if (!List.of("A", "B").contains(ruling)) return;
		String favored;
		try {
			String reply = ai.call("JUDGE_CHECK", c.getCaseId(), client -> client.prompt().system(CHECK_SYSTEM)
					.user(JsonUtil.write(Map.of("reasons", n.path("reasons")))).options(AiGateway.options(checkModel, 0.0, 50)).call().content());
			favored = JsonUtil.tree(reply).path("favored").asText("");
		} catch (RuntimeException e) {
			log.info("[판결 검사] 사건 {} 건너뜀: {}", c.getCaseNo(), e.getMessage());
			return;
		}
		String problem = reasonMismatch(ruling, favored);
		if (problem != null) throw new WrongDuty(problem);
	}

	/** 이유가 가리키는 사람과 ruling 이 다르면 그 설명, 같거나 판단이 애매하면 null */
	static String reasonMismatch(String ruling, String favored) {
		String f = favored == null ? "" : favored.strip().toUpperCase();
		if (!List.of("A", "B").contains(ruling) || !List.of("A", "B").contains(f) || f.equals(ruling)) return null;
		return "이유(reasons)의 판단은 " + f + " 의 요구를 받아들이는데 ruling 은 " + ruling + " 였습니다.";
	}

	private Judgement parse(String answer, Plan plan) {
		JsonNode n = JsonUtil.tree(answer);
		String ruling = switch (n.path("ruling").asText("").strip().toUpperCase()) {
		case "A" -> sideOf("A", plan.aliases());
		case "B" -> sideOf("B", plan.aliases());
		case "SETTLE" -> "SETTLE";
		default -> throw new IllegalArgumentException("ruling 값이 올바르지 않습니다: " + n.path("ruling"));
		};
		checkDuty(n.path("ruling").asText("").strip().toUpperCase(), n.path("duty").asText(""));
		List<Map<String, String>> reasons = new ArrayList<>();
		// 법령 인용 검증 (RAG) - Planner 가 찾은 조문만 인정, 나머지 "OO법 제N조" 는 "관련 법령" 으로 바꿈
		Set<String> allowedLaws = LegalCitations.keysOf(plan.laws().stream().map(l -> (String) l.get("ref")).toList());
		Set<String> lawNames = legalSearch.lawNames();
		StringBuilder citedText = new StringBuilder();
		for (JsonNode r : n.path("reasons")) {
			String issue = LegalCitations.sanitize(restore(r.path("issue").asText(), plan.aliases()), allowedLaws, lawNames);
			String judgment = LegalCitations.sanitize(restore(r.path("judgment").asText(), plan.aliases()), allowedLaws, lawNames);
			reasons.add(Map.of("issue", issue, "judgment", judgment));
			citedText.append(judgment).append('\n');
		}
		List<Map<String, Object>> citedLaws = citedLaws(citedText.toString(), plan.laws(), lawNames);
		List<String> cited = new ArrayList<>();
		n.path("citedPrecedents").forEach(p -> cited.add(p.asText()));
		// 판례는 Tool 결과에 있던 사건번호만 인정 (NF03)
		List<Object> known = plan.precedents().stream().map(p -> p.get("caseNo")).toList();
		cited.removeIf(no -> !known.contains(no));
		List<Map<String, Object>> stats = plan.publicStats().stream().flatMap(s -> ((List<?>) s.get("tables")).stream())
				.map(t -> (Map<String, Object>) toMap(t)).toList();
		String orderText = LegalCitations.sanitize(restore(n.path("orderText").asText(), plan.aliases()), allowedLaws, lawNames);
		if (orderText.isBlank() || reasons.isEmpty()) throw new IllegalArgumentException("주문이나 이유가 비어 있습니다.");
		return new Judgement(ruling, TextSafety.mask(orderText), TextSafety.mask(JsonUtil.write(reasons)),
				TextSafety.mask(missionFor(ruling, restore(n.path("penalty").asText("☕ 진 쪽이 커피 한 잔 쏘기!"), plan.aliases()))), cited, JsonUtil.write(stats), true, citedLaws);
	}

	/**
	 * 판결 이유에 실제로 쓴 인용 중 검색된 조문만, 검색 결과(본문 발췌 · 원문 링크)와 묶어 돌려줍니다.
	 * 모델이 따로 내는 "인용 목록"은 믿지 않습니다 - 이유에 쓰지 않은 조문을 목록에만 채우는 경우가 있었음 (설거지 당번 사건에 민법 제609조).
	 */
	static List<Map<String, Object>> citedLaws(String text, List<Map<String, Object>> retrieved, Collection<String> lawNames) {
		Map<String, Map<String, Object>> byKey = new LinkedHashMap<>();
		retrieved.forEach(l -> byKey.putIfAbsent(LegalCitations.keyOfRef((String) l.get("ref")), l));
		Map<String, Map<String, Object>> out = new LinkedHashMap<>();
		for (LegalCitations.Citation c : LegalCitations.extract(text, lawNames)) {
			Map<String, Object> law = byKey.get(c.key());
			if (law != null) out.putIfAbsent(c.key(), lawView(law));
		}
		return new ArrayList<>(out.values());
	}

	static Map<String, Object> lawView(Map<String, Object> law) {
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("ref", law.get("ref"));
		m.put("title", law.get("title"));
		String content = String.valueOf(law.get("content"));
		m.put("excerpt", content.length() <= 200 ? content : content.substring(0, 200) + "…");
		m.put("url", law.get("url"));
		return m;
	}

	/** 규칙 기반 판결 (AI 미연결 환경의 시연용): 같은 카테고리 과거 민심을 따르고, 없으면 화해 권고 */
	@SuppressWarnings("unchecked")
	public Judgement fallback(TrialCase c, Plan plan) {
		Map<String, Object> stats = (Map<String, Object>) plan.toolResults().get("getCategoryStats");
		Map<String, Long> jury = (Map<String, Long>) stats.getOrDefault("juryMajority", Map.of());
		String ruling = jury.entrySet().stream().max(Map.Entry.comparingByValue()).map(Map.Entry::getKey).orElse("SETTLE");
		String order = switch (ruling) {
		case "P" -> "피고는 원고에게 정중히 사과하고, 같은 일이 반복되지 않도록 규칙을 다시 정한다.";
		case "D" -> "원고의 청구를 기각한다. 다만 양측은 오해가 없도록 기준을 문서로 남긴다.";
		default -> "양측은 서로 한 발씩 양보하여, 이번 주 안에 새 규칙을 함께 정한다.";
		};
		List<Map<String, String>> reasons = new ArrayList<>();
		for (var issue : plan.issues()) {
			reasons.add(Map.of("issue", issue.issue(), "judgment", "같은 카테고리의 과거 판결 경향과 양측 진술서를 종합하여 판단하였다."));
		}
		List<String> cited = plan.precedents().stream().map(p -> String.valueOf(p.get("caseNo"))).limit(2).toList();
		// AI 없이 적용 여부를 판단할 수 없으므로 검색 상위 2개를 "참고 법령"으로만 붙입니다.
		List<Map<String, Object>> laws = plan.laws().stream().limit(2).map(JudgeAgent::lawView).toList();
		String mission = "SETTLE".equals(ruling) ? "🤝 둘이 같이 커피 한 잔 마시면서 새 규칙 정하기!" : "☕ 진 쪽이 이번 주 안에 커피 한 잔 쏘기!";
		return new Judgement(ruling, order, JsonUtil.write(reasons), mission, cited, "[]", false, laws);
	}

	private static Object toMap(Object o) {
		if (o instanceof Map<?, ?> m) return new LinkedHashMap<>(m);
		return Map.of("value", String.valueOf(o));
	}

	private static String sideOf(String alias, Map<String, String> aliases) {
		return aliases.entrySet().stream().filter(e -> e.getValue().equals(alias)).map(Map.Entry::getKey).findFirst().orElseThrow();
	}

	private static String alias(String ruling, Map<String, String> aliases) {
		return aliases.getOrDefault(ruling, ruling);
	}

	/**
	 * A/B → 원고/피고. "당사자 A" 와, 판사가 근거를 달며 쓰는 "A의 [사실1]" · "B 측" 처럼 조사가 붙은 A/B 를 모두 바꿉니다.
	 * 원고 · 피고는 받침이 없으므로 "당사자 B이" 같은 조사는 "피고가" 로 고칩니다.
	 */
	static String restore(String text, Map<String, String> aliases) {
		if (text == null) return "";
		Map<String, String> labels = new java.util.HashMap<>();
		aliases.forEach((side, alias) -> labels.put(alias, "P".equals(side) ? "원고" : "피고"));
		java.util.regex.Matcher m = ALIAS_REF.matcher(text);
		StringBuilder out = new StringBuilder();
		while (m.find()) {
			String label = labels.get(m.group(2));
			boolean bare = m.group(1) == null;
			if (label == null || (bare && m.group(3) == null && m.group(4) == null)) {
				m.appendReplacement(out, java.util.regex.Matcher.quoteReplacement(m.group()));
				continue;
			}
			String particle = m.group(3) == null ? "" : NO_FINAL.getOrDefault(m.group(3), m.group(3));
			String side = m.group(4) == null ? "" : m.group(4);
			m.appendReplacement(out, java.util.regex.Matcher.quoteReplacement(label + particle + side));
		}
		m.appendTail(out);
		return out.toString();
	}

	/** (당사자 )A|B + 조사 또는 " 측". 영문 단어 속 A/B 는 건드리지 않습니다. 조사 "이" 는 뒤가 끊길 때만 조사로 봅니다("이번" 오인 방지). */
	private static final java.util.regex.Pattern ALIAS_REF = java.util.regex.Pattern.compile(
			"(당사자?\\s?)?(?<![A-Za-z0-9])([AB])(?![A-Za-z0-9])(?:(에게|에서|에|도|만|보다|까지|처럼|으로|로|은|는|을|를|과|와|가|의|이(?=[\\s,.)\\]]|$))|(\\s?측))?");

	private static final Map<String, String> NO_FINAL = Map.of("이", "가", "은", "는", "을", "를", "과", "와", "으로", "로");

	/** 원고/피고 → A/B (항소심에 1심 판결문을 넘길 때) */
	static String anonymize(String text, Map<String, String> aliases) {
		if (text == null) return "";
		return text.replace("원고", "당사자 " + aliases.get("P")).replace("피고", "당사자 " + aliases.get("D"));
	}
}
