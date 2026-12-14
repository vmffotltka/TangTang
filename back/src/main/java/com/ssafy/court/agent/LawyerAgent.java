package com.ssafy.court.agent;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.ai.support.ToolCallbacks;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.ai.AiException;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.domain.Argument;
import com.ssafy.court.domain.StatementItem;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.legal.LegalCitations;
import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.service.TrialRecordService;
import com.ssafy.court.tool.LawyerTools;
import com.ssafy.court.tool.ToolContexts;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 변론 변호사 에이전트 (F09, F10, F11).
 * 양측은 같은 모델 · 같은 프롬프트 템플릿 · 같은 토큰 한도를 씁니다 (NF01). 국선변호인은 지시 한 줄만 다릅니다.
 * 라운드마다 Tool(getStatement, getArguments, searchPrecedents, searchLaws)로 기록을 읽고 변론을 씁니다.
 * 작은 모델은 변론 기록을 도구로만 읽으면 상대 변론을 베껴 상대 편을 드는 일이 있어(실측 30건 중 6건),
 * 누구의 글인지 표시한 자료를 직접 건네고, 다 쓴 변론이 어느 편인지 한 번 더 확인합니다.
 * 변론 속 법령 인용은 이번 변론에서 searchLaws 가 돌려준 조문만 남깁니다 (LegalCitations).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class LawyerAgent {

	public record Draft(String content, String summary, boolean aiUsed) {
	}

	private final AiGateway ai;
	private final Prompts prompts;
	private final LawyerTools lawyerTools;
	private final TrialRecordService recordService;
	private final LegalSearchService legalSearch;

	@Value("${court.ai.lawyer-max-tokens:700}")
	private int maxTokens;
	@Value("${court.ai.lawyer-temperature:0.7}")
	private double temperature;

	public Draft argue(TrialCase c, String side, int round, String instruction, boolean publicDefender) {
		String system = prompts.render("lawyer", Map.of(
				"side", TrialRecordService.sideLabel(side),
				"round", String.valueOf(round),
				"roundName", TrialRecordService.ROUND_NAMES.get(round),
				"defenderNote", publicDefender ? "당신은 AI 국선변호인입니다. 피고가 응하지 않았으므로 원고 진술에서 피고에게 유리한 해석을 찾아라.\n" : "",
				"instruction", instruction == null || instruction.isBlank() ? "" : "의뢰인의 보충 지시(이번 라운드에 반영): " + instruction));
		Map<String, Object> context = new HashMap<>(AiGateway.context(c.getCaseId(), side));
		context.put("category", c.getCategory());
		// searchLaws 가 이번 변론 중에 돌려준 조문 - 본문 속 법령 인용은 이 목록에 있는 것만 남깁니다.
		Set<String> lawRefs = ConcurrentHashMap.newKeySet();
		context.put(ToolContexts.LAW_REFS, lawRefs);
		String request = brief(c, side, round);
		for (int attempt = 0; attempt < 3; attempt++) { // 유해 표현(NF05)이 나오거나 상대 편을 들면 다시 씁니다
			try {
				String answer = ai.call("LAWYER", c.getCaseId(), client -> client.prompt().system(system)
						.user(request)
						.toolCallbacks(ToolCallbacks.from(lawyerTools)).toolContext(context)
						.options(AiGateway.options(temperature, maxTokens)).call().content());
				Draft draft = verifyLaws(parse(answer), lawRefs);
				if (TextSafety.isToxic(draft.content())) {
					log.warn("[변론] 유해 표현 감지 - 재생성 ({}번째)", attempt + 1);
				} else if (arguesForOpponent(c, side, draft)) {
					log.warn("[변론] 사건 {} {}라운드 {} 측이 상대 편을 들어 재생성 ({}번째)", c.getCaseNo(), round, side, attempt + 1);
				} else {
					return draft;
				}
			} catch (AiException e) {
				log.info("[변론] 규칙 기반 변론으로 대체: {}", e.getMessage());
				break;
			}
		}
		return fallback(c, side, round, instruction, publicDefender);
	}

	/** 이번 라운드에 필요한 자료를 누구의 글인지 표시해 한 번에 건넵니다. */
	private String brief(TrialCase c, String side, int round) {
		String me = TrialRecordService.sideLabel(side);
		String other = TrialRecordService.sideLabel(TrialRecordService.opposite(side));
		StringBuilder sb = new StringBuilder("사건: 「").append(c.getTitle()).append("」\n\n[의뢰인 ").append(me).append("의 진술서 - 당신의 근거]\n")
				.append(String.join("\n", recordService.statementLines(c.getCaseId(), side)));
		for (Argument a : recordService.arguments(c.getCaseId())) {
			if (a.getRound() >= round - 1) {
				sb.append(a.getSide().equals(side) ? "\n\n[당신(" + me + " 측)이 " : "\n\n[상대(" + other + " 측) 변호사가 ").append(a.getRound())
						.append(a.getSide().equals(side) ? "라운드에 한 변론 - 같은 말을 되풀이하지 마세요]\n" : "라운드에 한 변론 - 반박할 대상입니다. 따라 쓰지 마세요]\n")
						.append(a.getContent());
			}
		}
		return sb.append("\n\n위 자료로 ").append(me).append(" 측 ").append(round).append("라운드 변론을 쓰세요. 본문의 마지막 문장은 ").append(me)
				.append("에게 유리한 판단을 정중히 요청하는 문장이어야 합니다.").toString();
	}

	/** 다 쓴 변론이 상대에게 유리한 결론을 요구하는지 확인합니다. 확인 호출이 실패하면 변론을 그대로 씁니다. */
	private boolean arguesForOpponent(TrialCase c, String side, Draft d) {
		try {
			String answer = ai.call("LAWYER_CHECK", c.getCaseId(), client -> client.prompt()
					.system("변론문을 읽고, 글쓴이가 누구 편에서 누구에게 유리한 결론을 요구하는지 판단합니다. 원고 편이면 P, 피고 편이면 D 한 글자만 출력합니다.")
					.user(d.content() + "\n\n요약:\n" + d.summary()).options(AiGateway.options(0.0, 3)).call().content());
			return answer.strip().toUpperCase().startsWith(TrialRecordService.opposite(side));
		} catch (AiException e) {
			return false;
		}
	}

	private Draft parse(String answer) {
		String content;
		String summary;
		try {
			JsonNode n = JsonUtil.tree(answer);
			content = n.path("content").asText("");
			List<String> lines = new ArrayList<>();
			n.path("summary").forEach(s -> lines.add(s.asText()));
			summary = String.join("\n", lines);
		} catch (IllegalArgumentException e) { // JSON 이 아니면 본문 전체를 쓰고 앞 문장으로 요약
			content = answer;
			summary = String.join("\n", firstSentences(answer, 3));
		}
		if (content.isBlank()) throw new AiException("변론 본문이 비어 있습니다.");
		return new Draft(TextSafety.mask(content), TextSafety.mask(cut(summary, 390)), true);
	}

	/** 검색되지 않은 "OO법 제N조" 인용을 "관련 법령"으로 바꿉니다 (모델이 지어낸 조문 번호가 배심원에게 보이지 않도록). */
	private Draft verifyLaws(Draft d, Set<String> lawRefs) {
		Set<String> allowed = LegalCitations.keysOf(lawRefs);
		Set<String> names = legalSearch.lawNames();
		return new Draft(LegalCitations.sanitize(d.content(), allowed, names), LegalCitations.sanitize(d.summary(), allowed, names), d.aiUsed());
	}

	/** 규칙 기반 변론: 진술서 항목을 라운드 성격에 맞춰 배열합니다. */
	Draft fallback(TrialCase c, String side, int round, String instruction, boolean publicDefender) {
		List<String> lines = recordService.statementLines(c.getCaseId(), side);
		String who = TrialRecordService.sideLabel(side);
		StringBuilder sb = new StringBuilder();
		switch (round) {
		case 1 -> sb.append("존경하는 재판부, ").append(who).append(" 측 대리인입니다. 이 사건 「").append(c.getTitle()).append("」에서 ")
				.append(who).append("의 입장을 말씀드리겠습니다. ");
		case 2 -> sb.append("상대 측 변론을 잘 들었습니다만, 진술서에 비추어 보면 다르게 볼 여지가 있습니다. ");
		default -> sb.append("마지막으로 핵심만 정리하겠습니다. ");
		}
		if (publicDefender) sb.append("피고가 출석하지 않아 국선변호인으로서 원고 진술 가운데 피고에게 유리한 사정을 짚겠습니다. ");
		lines.stream().filter(l -> l.startsWith("[")).limit(round == 3 ? 2 : 3).forEach(l -> sb.append(l).append(". "));
		if (instruction != null && !instruction.isBlank()) sb.append("특히 의뢰인이 강조한 점은 다음과 같습니다: ").append(instruction).append(". ");
		sb.append(round == 3 ? "재판부와 배심원 여러분의 현명한 판단을 부탁드립니다." : "이상입니다.");
		String content = TextSafety.mask(sb.toString());
		String summary = who + " " + TrialRecordService.ROUND_NAMES.get(round) + "\n"
				+ String.join("\n", lines.stream().filter(l -> l.startsWith("[")).limit(2).map(l -> cut(l, 60)).toList());
		return new Draft(content, cut(summary, 390), false);
	}

	/** AI 국선변호인 진술서 (F10) - 원고 진술만 보고 피고 측 진술서를 작성 */
	public List<StatementItem> defenderStatement(TrialCase c) {
		List<String> plaintiff = recordService.statementLines(c.getCaseId(), "P");
		try {
			String answer = ai.call("DEFENDER", c.getCaseId(), client -> client.prompt().system(prompts.get("defender-statement"))
					.user("사건: " + JsonUtil.write(recordService.caseSummary(c.getCaseId())) + "\n원고 진술서:\n" + String.join("\n", plaintiff))
					.options(AiGateway.options(0.3, 600)).call().content());
			List<StatementItem> items = ConsultAgent.parseItems(answer);
			if (!items.isEmpty()) return items;
		} catch (AiException | IllegalArgumentException e) {
			log.info("[국선변호인] 규칙 기반 진술서로 대체: {}", e.getMessage());
		}
		return List.of(
				StatementItem.of("FACT", null, "피고는 기한 안에 출석하지 않아 직접 사정을 밝히지 못했다."),
				StatementItem.of("CLAIM", null, "원고 진술만으로는 피고에게 어떤 사정이 있었는지 확인되지 않는다."),
				StatementItem.of("CLAIM", null, "일상적인 다툼인 만큼 피고에게 책임을 모두 지우기보다 양측이 기준을 다시 정하는 것이 합리적이다."));
	}

	static List<String> firstSentences(String text, int n) {
		List<String> out = new ArrayList<>();
		for (String s : text.split("(?<=[.!?。])\s+")) {
			if (!s.isBlank()) out.add(cut(s.strip(), 80));
			if (out.size() == n) break;
		}
		return out;
	}

	static String cut(String s, int max) {
		return s == null || s.length() <= max ? s : s.substring(0, max);
	}
}
