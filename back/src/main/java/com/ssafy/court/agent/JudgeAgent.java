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
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.domain.Verdict;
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
			String publicStatsJson, boolean aiUsed) {
	}

	private final AiGateway ai;
	private final Prompts prompts;

	@Value("${court.ai.judge-temperature:0.2}")
	private double temperature;

	public Judgement judge(TrialCase c, Plan plan, Verdict firstInstance) {
		String appealNote = firstInstance == null ? "" : "\n이 사건은 항소심(2심)입니다. 1심 판결문을 참고하되 그대로 따를 필요는 없습니다. 1심 판결문: "
				+ JsonUtil.write(Map.of("ruling", alias(firstInstance.getRuling(), plan.aliases()), "orderText", anonymize(firstInstance.getOrderText(), plan.aliases()),
						"reason", anonymize(firstInstance.getReason(), plan.aliases())));
		String system = prompts.render("judge", Map.of("appealNote", appealNote));
		String user = "[Tool 결과]\n" + JsonUtil.write(plan.toolResults());
		for (int attempt = 0; attempt < 2; attempt++) { // NF05 재생성
			try {
				String answer = ai.call("JUDGE", c.getCaseId(), client -> client.prompt().system(system).user(user)
						.options(AiGateway.options(temperature, 1200)).call().content());
				Judgement j = parse(answer, plan);
				if (!TextSafety.isToxic(j.orderText() + j.reasonJson() + j.penalty())) return j;
				log.warn("[판결] 유해 표현 감지 - 재생성");
			} catch (AiException | IllegalArgumentException e) {
				log.info("[판결] AI 판결 실패: {}", e.getMessage());
				if (e instanceof AiException) throw e; // 배치가 휴정 처리 후 재시도
			}
		}
		throw new AiException("판결문 형식이 올바르지 않거나 유해 표현이 반복되었습니다.");
	}

	private Judgement parse(String answer, Plan plan) {
		JsonNode n = JsonUtil.tree(answer);
		String ruling = switch (n.path("ruling").asText("").strip().toUpperCase()) {
		case "A" -> sideOf("A", plan.aliases());
		case "B" -> sideOf("B", plan.aliases());
		case "SETTLE" -> "SETTLE";
		default -> throw new IllegalArgumentException("ruling 값이 올바르지 않습니다: " + n.path("ruling"));
		};
		List<Map<String, String>> reasons = new ArrayList<>();
		for (JsonNode r : n.path("reasons")) {
			reasons.add(Map.of("issue", restore(r.path("issue").asText(), plan.aliases()), "judgment", restore(r.path("judgment").asText(), plan.aliases())));
		}
		List<String> cited = new ArrayList<>();
		n.path("citedPrecedents").forEach(p -> cited.add(p.asText()));
		// 판례는 Tool 결과에 있던 사건번호만 인정 (NF03)
		List<Object> known = plan.precedents().stream().map(p -> p.get("caseNo")).toList();
		cited.removeIf(no -> !known.contains(no));
		List<Map<String, Object>> stats = plan.publicStats().stream().flatMap(s -> ((List<?>) s.get("tables")).stream())
				.map(t -> (Map<String, Object>) toMap(t)).toList();
		String orderText = restore(n.path("orderText").asText(), plan.aliases());
		if (orderText.isBlank() || reasons.isEmpty()) throw new IllegalArgumentException("주문이나 이유가 비어 있습니다.");
		return new Judgement(ruling, TextSafety.mask(orderText), TextSafety.mask(JsonUtil.write(reasons)),
				TextSafety.mask(restore(n.path("penalty").asText("커피 한 잔"), plan.aliases())), cited, JsonUtil.write(stats), true);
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
		return new Judgement(ruling, order, JsonUtil.write(reasons), "패소한 쪽이 커피 한 잔을 산다", cited, "[]", false);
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
			"(당사자\\s?)?(?<![A-Za-z0-9])([AB])(?![A-Za-z0-9])(?:(으로|로|은|는|을|를|과|와|가|의|이(?=[\\s,.)\\]]|$))|(\\s?측))?");

	private static final Map<String, String> NO_FINAL = Map.of("이", "가", "은", "는", "을", "를", "과", "와", "으로", "로");

	/** 원고/피고 → A/B (항소심에 1심 판결문을 넘길 때) */
	static String anonymize(String text, Map<String, String> aliases) {
		if (text == null) return "";
		return text.replace("원고", "당사자 " + aliases.get("P")).replace("피고", "당사자 " + aliases.get("D"));
	}
}
