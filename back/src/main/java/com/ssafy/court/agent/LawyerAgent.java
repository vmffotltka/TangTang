package com.ssafy.court.agent;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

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
import com.ssafy.court.legal.GiftEvidence;
import com.ssafy.court.legal.LegalArchive;
import com.ssafy.court.legal.LegalCitations;
import com.ssafy.court.legal.LegalSearchService;
import com.ssafy.court.service.TrialRecordService;
import com.ssafy.court.tool.LawyerTools;
import com.ssafy.court.tool.ToolContexts;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 변론 변호사 에이전트 (F09, F10, F11).
 * 양측은 같은 모델 · 같은 프롬프트 · 같은 근거 자료 · 같은 토큰 한도를 씁니다 (NF01). 국선변호인은 지시 한 줄만 다릅니다.
 *
 * <pre>
 * 1. 근거: EvidenceDesk 가 재판마다 고른 법령 · 판례를 양측에 똑같이 건넵니다 (필요하면 searchLaws 등 Tool 로 더 찾음)
 * 2. 쓰기: 양측 진술서 · 앞 라운드 변론 · 휴정 때 의뢰인이 정한 작전을 누구의 글인지 표시해 건넵니다
 * 3. 확인: 다 쓴 변론이 어느 편인지, 기록에 없는 사실을 지어냈는지 확인합니다 (LAWYER_CHECK)
 *    - 상대 편을 들면 처음부터 다시, 지어낸 사실이 있으면 지적 받은 곳만 고쳐 씁니다 (한 번)
 * 4. 검증: 본문의 법령 · 판례 인용은 건넨 자료와 Tool 결과에 있는 것만 남기고, 남은 인용을 화면에 보일 근거(grounds)로 저장합니다
 * </pre>
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class LawyerAgent {

	/** grounds: 이 변론이 실제로 인용한 법령 · 판례 (화면의 근거 카드) */
	public record Draft(String content, String summary, boolean aiUsed, List<Map<String, Object>> grounds) {
		public Draft(String content, String summary, boolean aiUsed) {
			this(content, summary, aiUsed, List.of());
		}
	}

	/** 휴정 때 변호사의 제안 - 판세 한마디, 작전 3가지, 의뢰인에게 묻고 싶은 것 */
	public record Huddle(int round, String read, List<Map<String, String>> options, String question, boolean aiUsed) {
	}

	record Check(String side, List<String> unsupported) {
	}

	static final Map<Integer, String> TASKS = Map.of(
			1, "모두진술 - 이 다툼이 무엇에 관한 것인지 의뢰인 눈으로 한 문장에 정리하고, 의뢰인이 옳은 이유 2~3가지를 근거와 함께 세웁니다.",
			2, "반박 - 첫 문단은 상대의 모두진술에서 가장 센 주장 하나를 \"상대방은 ~라고 했습니다\"로 정확히 옮기며 시작하고, 사실 · 법령 · 논리로 왜 무너지는지 보입니다. "
					+ "다음 문단은 상대 진술서의 빈틈(밝히지 않은 것, 스스로 인정한 것)을 짚습니다. 1라운드에 쓴 우리 주장은 다시 설명하지 않습니다.",
			3, "최종변론 - 1 · 2라운드에서 아직 꺼내지 않은 각도 하나(상대가 끝내 답하지 못한 질문, 두 사람 행동의 결정적 차이)로 시작해 승부를 가를 쟁점 하나만 짚고, "
					+ "원하는 판결을 구체적으로(무엇을 언제까지 어떻게) 요청합니다. 앞 라운드 요약이 아닙니다.");
	private static final Pattern CASE_NO = Pattern.compile("(?<!\\d)\\d{4}\\s*(?:가소|가단|가합|나|다|도|므|마|두|헌바|헌마)\\s*\\d+");
	private static final Pattern SENTENCE_END = Pattern.compile("(?<=[.!?。])\\s+|\\n+");
	/** 앞 라운드 문장과 글자 짝(2글자)이 이만큼 겹치면 같은 말을 되풀이한 것으로 봅니다 (실제 변론으로 맞춘 값). */
	static final double REPEAT_SIMILARITY = 0.6;
	/** 되풀이한 문장이 이만큼이면 한 번 고쳐 쓰게 합니다. */
	static final int REPEAT_LIMIT = 2;
	/** 진술 항목이 이보다 적으면 변론 분량을 줄입니다 (쓸 사실이 없는데 늘리면 같은 말을 되풀이합니다). */
	static final int THIN_RECORD = 8;

	private final AiGateway ai;
	private final Prompts prompts;
	private final LawyerTools lawyerTools;
	private final TrialRecordService recordService;
	private final LegalSearchService legalSearch;
	private final EvidenceDesk evidenceDesk;

	@Value("${court.ai.lawyer-max-tokens:1400}")
	private int maxTokens = 1400;
	@Value("${court.ai.lawyer-temperature:0.7}")
	private double temperature = 0.7;
	@Value("${court.ai.lawyer-model:}")
	private String model = "";
	/** 같은 낱말 · 표현을 되풀이하지 않게 하는 OpenAI 옵션 (0 이면 보내지 않음) */
	@Value("${court.ai.lawyer-frequency-penalty:0.4}")
	private double frequencyPenalty = 0.4;
	@Value("${court.ai.lawyer-presence-penalty:0.3}")
	private double presencePenalty = 0.3;

	/** 양측이 동시에 쓰기 전에 근거를 한 번만 준비합니다. */
	public void prepare(TrialCase c) {
		evidenceDesk.of(c);
	}

	public Draft argue(TrialCase c, String side, int round, String instruction, boolean publicDefender) {
		String me = TrialRecordService.sideLabel(side);
		String system = prompts.render("lawyer", Map.of(
				"side", me,
				"other", TrialRecordService.sideLabel(TrialRecordService.opposite(side)),
				"round", String.valueOf(round),
				"roundName", TrialRecordService.ROUND_NAMES.get(round),
				"task", TASKS.get(round),
				"length", thinRecord(c) ? "300~500자. 2~3개 문단" : "500~800자. 2~4개 문단",
				"defenderNote", publicDefender ? "당신은 AI 국선변호인입니다. 피고가 응하지 않았으므로 원고 진술에서 피고에게 유리한 해석을 찾아라.\n" : "",
				"instruction", instruction == null || instruction.isBlank() ? ""
						: "\n의뢰인이 휴정 때 정한 작전 - 이번 변론의 중심에 둡니다. 새 사실을 알려 준 것이면 [추가 진술]로 근거 삼고, 방향을 부탁한 것이면 그 방향으로 씁니다:\n"
								+ instruction + "\n"));
		EvidenceDesk.Evidence evidence = evidenceDesk.of(c);
		Map<String, Object> context = new HashMap<>(AiGateway.context(c.getCaseId(), side));
		context.put("category", c.getCategory());
		// 근거로 쓸 수 있는 조문 · 판례 - 건넨 자료 + 이번 변론 중 Tool 이 돌려준 것. 본문 속 인용은 이 안에 있는 것만 남깁니다.
		Map<String, Map<String, Object>> laws = new ConcurrentHashMap<>();
		evidence.laws().forEach(l -> laws.put(String.valueOf(l.get("ref")), l));
		context.put(ToolContexts.LAW_REFS, laws);
		String request = brief(c, side, round, evidence);
		String record = record(c, side, round, instruction) + "\n\n[인용 가능한 판례 자료]\n" + JsonUtil.write(evidence.precedents());
		List<String> spoken = ownEarlierArguments(c, side, round);

		String feedback = null;
		Draft rough = null;
		// 사실 확인에서 지적 받은 초안들 - 다 써도 통과하지 못하면 지적 문장을 뺄 수 있는 것부터 씁니다.
		List<Map.Entry<Draft, List<String>>> flaggedDrafts = new ArrayList<>();
		boolean repeatChecked = false;
		for (int attempt = 0; attempt < 3; attempt++) {
			try {
				String user = feedback == null ? request : request + "\n\n[먼저 쓴 변론]\n" + rough.content() + "\n\n" + feedback;
				String answer = ai.call("LAWYER", c.getCaseId(), client -> client.prompt().system(system).user(user)
						.toolCallbacks(ToolCallbacks.from(lawyerTools)).toolContext(context)
						.options(options()).call().content());
				Draft draft = opening(parse(answer), round, evidence, laws);
				if (draft.content().isBlank()) break;
				if (TextSafety.isToxic(draft.content() + draft.summary())) {
					log.warn("[변론] 유해 표현 감지 - 재생성 ({}번째)", attempt + 1);
					feedback = null;
					continue;
				}
				// 앞 라운드에서 한 말을 되풀이했으면 그 문장을 짚어 한 번만 고쳐 쓰게 합니다 (작은 모델은 "되풀이 금지"만으로는 잘 지키지 않습니다).
				List<String> repeated = repeatChecked ? List.of() : repeatedSentences(draft.content(), spoken);
				repeatChecked = true;
				if (repeated.size() >= REPEAT_LIMIT) {
					log.info("[변론] 사건 {} {}라운드 {} 측 - 앞 라운드와 같은 문장 {}개를 고쳐 씁니다", c.getCaseNo(), round, side, repeated.size());
					rough = draft;
					feedback = "[되풀이 지적 - 아래 문장은 당신이 앞 라운드에서 이미 한 말과 거의 같습니다. 이 문장들을 빼고, 그 자리를 아직 꺼내지 않은 사실 · 상대 주장의 빈틈 · 구체적인 요청으로 채웁니다. "
							+ "편 · 근거 규칙 · 길이 · JSON 형식은 그대로 지킵니다]\n- " + String.join("\n- ", repeated);
					continue;
				}
				Check check = check(c, side, draft, record);
				if (check == null) break;
				if (!side.equals(check.side())) {
					log.warn("[변론] 사건 {} {}라운드 {} 측이 상대 편을 들어 재생성 ({}번째)", c.getCaseNo(), round, side, attempt + 1);
					continue;
				}
				List<String> problems = factualOnly(check.unsupported());
				if (problems.isEmpty()) return draft;
				flaggedDrafts.add(Map.entry(draft, problems));
				log.info("[변론] 사건 {} {}라운드 {} 측 - 기록에 없는 말 {}개를 고쳐 씁니다: {}", c.getCaseNo(), round, side, problems.size(), problems);
				rough = draft;
				feedback = "[사실 확인관의 지적 - 이 부분만 빼거나 기록에 맞게 고치고, 나머지 논리 · 길이 · 근거는 유지합니다]\n- " + String.join("\n- ", problems);
			} catch (AiException e) {
				log.info("[변론] 규칙 기반 변론으로 대체: {}", e.getMessage());
				break;
			}
		}
		// 세 번 고쳐도 지적이 남으면 - 지적이 가장 적었던 AI 변론에서 그 문장만 뺍니다. 통째로 틀 문안으로 바꾸면
		// 세 라운드가 모두 진술서 복사가 되어, 개정 때 읽은 진술과 모두진술 · 반박 · 최종변론이 같은 말이 됩니다 (실행 중 있었음).
		flaggedDrafts.sort(java.util.Comparator.comparingInt(e -> e.getValue().size()));
		for (Map.Entry<Draft, List<String>> flagged : flaggedDrafts) {
			Draft trimmed = withoutFlagged(flagged.getKey(), flagged.getValue());
			if (trimmed == null) continue;
			log.info("[변론] 사건 {} {}라운드 {} 측 - 지적 받은 문장 {}개를 빼고 씁니다", c.getCaseNo(), round, side, flagged.getValue().size());
			return verify(trimmed, laws, evidence);
		}
		Draft draft = fallback(c, side, round, instruction, publicDefender);
		return opening(draft, round, evidence, laws);
	}

	/**
	 * 확인관이 스스로 "의견 · 평가"라고 적은 지적은 사실 오류로 세지 않습니다. 프롬프트로 빼라고 해도 적어서,
	 * 실행 중 변론 6개가 모두 세 번 고쳐 쓰고도 통과하지 못했습니다 (예: "'신뢰와 상식' - 이는 의견 또는 평가임").
	 * 기록에 없다거나 상대가 인정하지 않았다는 말이 함께 있으면 사실 문제이므로 남깁니다.
	 */
	/** 지적 구절의 2글자 짝이 이만큼 들어 있는 문장을 그 지적의 문장으로 봅니다 (확인관이 구절을 조금씩 바꿔 옮겨서 0.6 은 자주 놓쳤습니다). */
	static final double FLAG_MATCH = 0.5;

	static List<String> factualOnly(List<String> unsupported) {
		return unsupported.stream().filter(u -> {
			int at = u.indexOf(" - ");
			String reason = at < 0 ? u : u.substring(at + 3);
			return !OPINION_NOTE.matcher(reason).find() || FACT_NOTE.matcher(reason).find();
		}).toList();
	}

	private static final Pattern OPINION_NOTE = Pattern.compile("(의견|평가|해석)(\\s*(또는|이나|·)\\s*(의견|평가|해석))?(임|입니다|일 뿐|이지|에 해당|이므로|으로 볼)|평가는 가능|사실이 아니라 의견");
	private static final Pattern FACT_NOTE = Pattern.compile("기록에 없|근거 없|인정하지 않|인정한 (사실|적)|인정했다는 (근거|진술|사실)|확인되지 않|진술(이|은) 없|부풀|뒤바뀌");

	/**
	 * 지적 받은 구절이 든 문장을 본문과 말풍선에서 뺍니다. 지적의 앞부분("구절 - 이유")을 문장과 2글자 짝으로 맞춥니다.
	 * 찾지 못한 지적이 있거나, 남은 글이 원래의 절반이 안 되거나, 말풍선이 비면 null - 그때는 규칙 기반 변론을 씁니다.
	 */
	static Draft withoutFlagged(Draft d, List<String> flagged) {
		List<Set<String>> marks = flagged.stream().map(LawyerAgent::flaggedPhrase).map(LawyerAgent::bigrams).toList();
		Set<Integer> found = new java.util.HashSet<>();
		java.util.function.Predicate<String> bad = sentence -> {
			Set<String> mine = bigrams(sentence);
			boolean hit = false;
			for (int i = 0; i < marks.size(); i++) {
				Set<String> m = marks.get(i);
				if (m.size() >= 5 && m.stream().filter(mine::contains).count() >= FLAG_MATCH * m.size()) {
					found.add(i);
					hit = true;
				}
			}
			return hit;
		};
		List<String> paragraphs = new ArrayList<>();
		for (String paragraph : d.content().split("\n")) {
			String kept = java.util.Arrays.stream(paragraph.split("(?<=[.!?。])\\s+")).filter(s -> !bad.test(s)).collect(java.util.stream.Collectors.joining(" ")).strip();
			if (!kept.isEmpty() || paragraph.isBlank()) paragraphs.add(kept);
		}
		String content = String.join("\n", paragraphs).replaceAll("\n{3,}", "\n\n").strip();
		List<String> speech = d.summary().lines().filter(l -> !l.isBlank() && !bad.test(l)).toList();
		// 어느 문장인지 찾지 못한 지적이 있으면 지어낸 말이 남을 수 있어 쓰지 않습니다.
		if (found.size() < marks.size() || speech.isEmpty() || content.length() < Math.max(120, d.content().strip().length() / 2)) return null;
		return new Draft(content, String.join("\n", speech), d.aiUsed(), d.grounds());
	}

	/** "'구절' - 이유", "원고 측 변론문: '구절' 중 ~ 부분 - 이유" 에서 구절만 */
	static String flaggedPhrase(String flagged) {
		int at = flagged.indexOf(" - ");
		String phrase = at < 0 ? flagged : flagged.substring(0, at);
		Matcher quoted = Pattern.compile("['‘“\"]([^'’”\"]{6,})['’”\"]").matcher(phrase);
		if (quoted.find()) phrase = quoted.group(1);
		return phrase.replaceFirst("^(원고|피고) 측 변론문\\s*:\\s*", "").replaceFirst("(이?라는 |는 )?(부분|단정|표현|사실)$", "").strip();
	}

	/** 모델이 인용을 생략하거나 응답하지 않아도 모두진술과 법정 말풍선에서 근거를 확인할 수 있게 합니다. */
	private Draft opening(Draft input, int round, EvidenceDesk.Evidence evidence, Map<String, Map<String, Object>> laws) {
		Draft draft = verify(input, laws, evidence);
		if (round != 1) return draft;
		if (laws.containsKey(LegalArchive.IDEA_REF) && LegalArchive.IDEA_URL.equals(laws.get(LegalArchive.IDEA_REF).get("url"))) {
			String rule = LegalArchive.IDEA_REF + " 제1호 차목을 적용하려면 아이디어가 거래 협의나 거래 과정에서 전달됐는지부터 살펴야 합니다.";
			String content = draft.content().contains(LegalArchive.IDEA_REF) ? draft.content() : draft.content() + "\n\n" + rule;
			String speech = draft.summary().contains(LegalArchive.IDEA_REF) ? draft.summary() : rule + "\n" + lines(draft.summary().lines().toList(), 389 - rule.length());
			return verify(new Draft(content, speech, draft.aiUsed()), laws, evidence);
		}
		if (!evidence.precedents().contains(GiftEvidence.RULING)) return draft;
		String content = draft.content(), speech = draft.summary();
		String law = "민법 제211조에 따르면 소유자는 법률의 범위에서 선물을 처분할 수 있습니다.";
		String precedent = "대법원 " + GiftEvidence.NUMBER + "은 상속세 사건에서 별도 의무를 주장하는 쪽이 합의를 증명해야 한다고 봤습니다.";
		if (!content.contains("민법 제")) content += "\n\n" + law;
		if (!content.contains(GiftEvidence.NUMBER)) content += "\n" + precedent + " 선물을 보관하기로 한 합의와 판매 전에 상의하는 배려는 구별해 주십시오.";
		List<String> lines = new ArrayList<>(speech.lines().toList());
		if (!speech.contains("민법 제")) lines.add(law);
		if (!speech.contains(GiftEvidence.NUMBER)) {
			lines.add(precedent);
			lines.add("보관 약속이 있었는지와 서로 충분히 배려했는지를 나눠 봐 주십시오.");
		}
		while (String.join("\n", lines).length() > 390) {
			String removable = lines.stream().filter(s -> !s.contains("민법 제") && !s.contains(GiftEvidence.NUMBER)).findFirst().orElse(null);
			if (removable == null) break;
			lines.remove(removable);
		}
		return verify(new Draft(content, cut(String.join("\n", lines), 390), draft.aiUsed()), laws, evidence);
	}

	/** 이번 라운드에 필요한 자료를 누구의 글인지 표시해 한 번에 건넵니다. 같은 라운드 상대 변론은 주지 않습니다 (양측이 동시에 씀). */
	String brief(TrialCase c, String side, int round, EvidenceDesk.Evidence evidence) {
		String me = TrialRecordService.sideLabel(side);
		String other = TrialRecordService.sideLabel(TrialRecordService.opposite(side));
		String opposite = TrialRecordService.opposite(side);
		StringBuilder sb = new StringBuilder("사건: 「").append(c.getTitle()).append("」 ").append(c.getSummary())
				.append("\n(사건 요약은 원고가 접수하며 쓴 글입니다. 요약의 \"나 · 내\"는 원고입니다.)")
				.append("\n\n[의뢰인(").append(me).append(") 진술서]\n").append(String.join("\n", named(recordService.statementLines(c.getCaseId(), side), side)))
				.append("\n\n[상대(").append(other).append(") 진술서]\n")
				.append(String.join("\n", named(recordService.statementLines(c.getCaseId(), opposite), opposite)));
		List<String> told = new ArrayList<>();
		for (Argument a : recordService.arguments(c.getCaseId())) {
			if (a.getSide().equals(side) && a.getInstruction() != null) told.add(a.getInstruction());
		}
		if (!told.isEmpty()) sb.append("\n\n[의뢰인이 재판 중에 알려 준 것]\n").append(String.join("\n", told));
		sb.append("\n\n[법령]\n").append(evidence.laws().isEmpty() ? "없음 - 이 다툼에 들어맞는 조문을 찾지 못했습니다. 법령 없이 상식과 관례로 설득합니다."
				: String.join("\n", evidence.laws().stream().map(l -> "- " + l.get("ref") + " (" + l.get("title") + ")"
						+ (l.get("chapter") == null ? "" : " [chapter: " + l.get("chapter") + "]") + "\n  쉬운 말: " + l.get("plain") + "\n  자료: " + l.get("content")).toList()));
		sb.append("\n\n[판례]\n").append(evidence.precedents().isEmpty() ? "없음 - 판례나 \"비슷한 사건의 관례\"를 언급하지 않습니다."
				: String.join("\n", evidence.precedents().stream().map(p -> (GiftEvidence.RULING.equals(p) ? "- [대법원 유사 판례] " : "- [탕탕 모의재판] ") + p.get("caseNo") + " 「" + p.get("title") + "」 " + p.get("plain")).toList()));
		for (Argument a : recordService.arguments(c.getCaseId())) {
			if (a.getRound() >= round) continue;
			if (a.getSide().equals(side)) sb.append("\n\n[당신(").append(me).append(" 측)이 ").append(a.getRound()).append("라운드에 한 변론 - 같은 말을 되풀이하지 마세요]\n");
			else if (a.getRound() == round - 1 || round == 3) sb.append("\n\n[상대(").append(other).append(" 측) 변호사가 ").append(a.getRound()).append("라운드에 한 변론 - 반박할 대상입니다. 따라 쓰지 마세요]\n");
			else continue;
			sb.append(a.getContent());
		}
		return sb.append("\n\n").append(me).append(" 측 ").append(round).append("라운드 변론을 쓰세요.").toString();
	}

	/**
	 * 진술서는 "본인 · 상대방" 시점으로 쓰여 있어 모델이 누가 한 일인지 자주 뒤바꿉니다 (판사 쪽 anonymize 와 같은 문제).
	 * 변호사에게는 "원고 · 피고" 한 가지 이름으로 바꿔 건넵니다. writer 는 그 진술서를 낸 쪽입니다.
	 */
	static List<String> named(List<String> lines, String writer) {
		String self = TrialRecordService.sideLabel(writer);
		String other = TrialRecordService.sideLabel(TrialRecordService.opposite(writer));
		return lines.stream().map(l -> {
			Matcher m = PERSON.matcher(l);
			StringBuilder sb = new StringBuilder();
			while (m.find()) {
				String name = "본인".equals(m.group(1)) ? self : other;
				m.appendReplacement(sb, Matcher.quoteReplacement(name + particle(name, m.group(2))));
			}
			return m.appendTail(sb).toString();
		}).toList();
	}

	private static final Pattern PERSON = Pattern.compile("(본인|상대방|상대 측)(이|가|은|는|을|를|과|와)?");

	/** 바꾼 이름의 받침에 맞춰 조사를 고릅니다 ("본인이" → "원고가"). */
	private static String particle(String name, String josa) {
		if (josa == null) return "";
		char last = name.charAt(name.length() - 1);
		boolean batchim = last >= 0xAC00 && last <= 0xD7A3 && (last - 0xAC00) % 28 != 0;
		return switch (josa) {
		case "이", "가" -> batchim ? "이" : "가";
		case "은", "는" -> batchim ? "은" : "는";
		case "을", "를" -> batchim ? "을" : "를";
		default -> batchim ? "과" : "와";
		};
	}

	/** 진술 항목이 적은 사건 - 양측 진술서와 재판 중에 알려 준 것을 합쳐 셉니다. */
	boolean thinRecord(TrialCase c) {
		long items = recordService.statementLines(c.getCaseId(), "P").stream().filter(l -> l.startsWith("[")).count()
				+ recordService.statementLines(c.getCaseId(), "D").stream().filter(l -> l.startsWith("[")).count()
				+ recordService.arguments(c.getCaseId()).stream().filter(a -> a.getInstruction() != null).count();
		return items < THIN_RECORD;
	}

	private List<String> ownEarlierArguments(TrialCase c, String side, int round) {
		return recordService.arguments(c.getCaseId()).stream().filter(a -> a.getSide().equals(side) && a.getRound() < round).map(Argument::getContent).toList();
	}

	/** 새 변론에서 앞 라운드 문장과 거의 같은 문장 (2글자 짝 겹침 비율 - 짧은 쪽 기준). */
	static List<String> repeatedSentences(String draft, List<String> earlier) {
		List<java.util.Set<String>> before = earlier.stream().flatMap(t -> sentences(t).stream()).map(LawyerAgent::bigrams).toList();
		if (before.isEmpty()) return List.of();
		List<String> repeated = new ArrayList<>();
		for (String s : sentences(draft)) {
			Set<String> mine = bigrams(s);
			for (Set<String> old : before) {
				long shared = mine.stream().filter(old::contains).count();
				if (shared >= REPEAT_SIMILARITY * Math.max(1, Math.min(mine.size(), old.size()))) {
					repeated.add(s);
					break;
				}
			}
		}
		return repeated;
	}

	private static List<String> sentences(String text) {
		if (text == null) return List.of();
		return java.util.Arrays.stream(SENTENCE_END.split(text)).map(String::strip).filter(s -> s.length() >= 15).toList();
	}

	private static Set<String> bigrams(String s) {
		String t = s.replaceAll("\\s+", "");
		Set<String> grams = new java.util.HashSet<>();
		for (int i = 0; i + 1 < t.length(); i++) grams.add(t.substring(i, i + 2));
		return grams;
	}

	private org.springframework.ai.openai.OpenAiChatOptions.Builder options() {
		var builder = AiGateway.options(model, temperature, maxTokens);
		if (frequencyPenalty != 0) builder.frequencyPenalty(frequencyPenalty);
		if (presencePenalty != 0) builder.presencePenalty(presencePenalty);
		return builder;
	}

	/** 사실 확인관에게 줄 기록 - 양측 진술서, 지금까지 의뢰인이 알려 준 것, 상대가 변론에서 한 말 */
	private String record(TrialCase c, String side, int round, String instruction) {
		StringBuilder sb = new StringBuilder("[원고 진술서]\n").append(String.join("\n", named(recordService.statementLines(c.getCaseId(), "P"), "P")))
				.append("\n\n[피고 진술서]\n").append(String.join("\n", named(recordService.statementLines(c.getCaseId(), "D"), "D")));
		for (Argument a : recordService.arguments(c.getCaseId())) {
			if (a.getRound() >= round) continue;
			if (side.equals(a.getSide()) && a.getInstruction() != null) sb.append("\n\n[").append(TrialRecordService.sideLabel(a.getSide())).append("이 재판 중에 알려 준 것]\n").append(a.getInstruction());
			if (!a.getSide().equals(side)) sb.append("\n\n[").append(TrialRecordService.sideLabel(a.getSide())).append(" 측 ").append(a.getRound()).append("라운드 변론]\n").append(a.getContent());
		}
		if (instruction != null && !instruction.isBlank()) sb.append("\n\n[").append(TrialRecordService.sideLabel(side)).append("이 이번 휴정 때 알려 준 것]\n").append(instruction);
		return sb.toString();
	}

	/** 다 쓴 변론이 누구 편인지, 기록에 없는 사실을 말하는지 확인합니다. 확인 불가 시 null을 반환해 진술서 기반 변론으로 전환합니다. */
	private Check check(TrialCase c, String side, Draft d, String record) {
		try {
			String answer = ai.call("LAWYER_CHECK", c.getCaseId(), client -> client.prompt().system(prompts.get("lawyer-check"))
					.user(record + "\n\n[확인할 변론문 - " + TrialRecordService.sideLabel(side) + " 측 변호사가 씀]\n" + d.content() + "\n\n[법정 발언]\n" + d.summary())
					// 지적이 많으면 500토큰에서 JSON 이 잘려 "확인 불가"가 되고, 그 변론은 틀 문안으로 바뀌었습니다 (실행 중 피고 측 세 라운드 모두).
					.options(AiGateway.options(model, 0.0, 1500)).call().content());
			JsonNode n = JsonUtil.tree(answer);
			String checkedSide = n.path("side").asText("").strip().toUpperCase();
			if (!Set.of("P", "D").contains(checkedSide) || !n.path("unsupported").isArray()) {
				log.info("[변론] 사건 {} {} 측 사실 확인 결과를 읽지 못함: {}", c.getCaseNo(), side, cut(answer, 200));
				return null;
			}
			List<String> unsupported = new ArrayList<>();
			for (JsonNode problem : n.path("unsupported")) {
				if (!problem.isTextual() || problem.asText().isBlank()) return null;
				unsupported.add(problem.asText().strip());
			}
			return new Check(checkedSide, unsupported);
		} catch (AiException | IllegalArgumentException e) {
			log.info("[변론] 사건 {} {} 측 사실 확인 실패: {}", c.getCaseNo(), side, e.getMessage());
			return null;
		}
	}

	Draft parse(String answer) {
		String content;
		List<String> speech = new ArrayList<>();
		try {
			JsonNode n = JsonUtil.tree(answer);
			content = n.path("content").asText("");
			JsonNode lines = n.has("speech") ? n.path("speech") : n.path("summary");
			lines.forEach(s -> {
				if (!s.asText("").isBlank()) speech.add(s.asText().strip());
			});
		} catch (IllegalArgumentException e) { // JSON 이 아니면 본문 전체를 쓰고 앞 문장으로 말풍선
			content = answer;
		}
		if (content.isBlank()) throw new AiException("변론 본문이 비어 있습니다.");
		if (speech.isEmpty()) speech.addAll(firstSentences(content, 4));
		return new Draft(TextSafety.mask(content.strip()), TextSafety.mask(lines(speech, 390)), true);
	}

	/**
	 * 인용 검증 - 건넨 자료와 Tool 결과에 없는 "OO법 제N조", 사건번호는 지웁니다 (모델이 지어낸 근거가 배심원에게 보이지 않도록).
	 * 남은 인용은 화면에 보일 근거 카드가 됩니다.
	 */
	Draft verify(Draft d, Map<String, Map<String, Object>> laws, EvidenceDesk.Evidence evidence) {
		Set<String> allowed = LegalCitations.keysOf(laws.keySet());
		Set<String> names = legalSearch.lawNames();
		String content = LegalCitations.sanitize(LegalArchive.expandName(d.content()), allowed, names);
		String summary = LegalCitations.sanitize(LegalArchive.expandName(d.summary()), allowed, names);
		Map<String, Map<String, Object>> cases = new LinkedHashMap<>();
		evidence.precedents().forEach(p -> cases.put(String.valueOf(p.get("caseNo")), p));
		content = unknownCases(content, cases.keySet());
		summary = unknownCases(summary, cases.keySet());

		String all = content + "\n" + summary;
		Set<String> cited = new java.util.HashSet<>();
		LegalCitations.extract(all, names).forEach(cit -> cited.add(cit.key()));
		List<Map<String, Object>> grounds = new ArrayList<>();
		for (Map<String, Object> law : laws.values()) {
			if (!cited.contains(LegalCitations.keyOfRef(String.valueOf(law.get("ref"))))) continue;
			grounds.add(ground("LAW", law.get("ref"), law.get("title"), law.get("plain"), law.get("content"), law.get("url"), null));
		}
		cases.forEach((no, p) -> {
			if (!all.contains(no)) return;
			if (GiftEvidence.RULING.equals(p)) grounds.add(ground("COURT", no, p.get("title"), p.get("plain"), null, p.get("url"), null));
			else grounds.add(ground("CASE", no, p.get("title"), p.get("plain"), p.get("orderText"), null, p.get("caseId")));
		});
		return new Draft(content, summary, d.aiUsed(), grounds);
	}

	private static String unknownCases(String text, Set<String> allowed) {
		Matcher m = CASE_NO.matcher(text);
		StringBuilder sb = new StringBuilder();
		while (m.find()) {
			String no = m.group().replaceAll("\\s+", "");
			m.appendReplacement(sb, allowed.contains(no) ? no : "비슷한 사건");
		}
		return m.appendTail(sb).toString();
	}

	private static Map<String, Object> ground(String type, Object ref, Object title, Object plain, Object text, Object url, Object caseId) {
		Map<String, Object> g = new LinkedHashMap<>();
		g.put("type", type);
		g.put("ref", ref);
		if (title != null) g.put("title", title);
		if (plain != null && !String.valueOf(plain).isBlank()) g.put("plain", plain);
		if (text != null) g.put("text", cut(String.valueOf(text), 300));
		if (url != null) g.put("url", url);
		if (caseId != null) g.put("caseId", caseId);
		return g;
	}

	/** 작전 회의 (F11) - 이번 라운드를 본 변호사가 의뢰인에게 판세와 다음 작전 3가지를 귓속말합니다. */
	public Huddle huddle(TrialCase c, String side, int round) {
		String me = TrialRecordService.sideLabel(side);
		try {
			String user = brief(c, side, round + 1, evidenceDesk.of(c)).replaceFirst("\\n\\n" + me + " 측 \\d라운드 변론을 쓰세요\\.$", "")
					+ "\n\n방금 끝난 " + round + "라운드를 보고, 다음 " + TrialRecordService.ROUND_NAMES.get(round + 1) + "을 위한 작전을 의뢰인에게 제안하세요.";
			String answer = ai.call("HUDDLE", c.getCaseId(), client -> client.prompt()
					.system(prompts.render("huddle", Map.of("side", me, "other", TrialRecordService.sideLabel(TrialRecordService.opposite(side)),
							"next", TrialRecordService.ROUND_NAMES.get(round + 1))))
					.user(user).options(AiGateway.options(model, 0.6, 700)).call().content());
			JsonNode n = JsonUtil.tree(answer);
			List<Map<String, String>> options = new ArrayList<>();
			n.path("options").forEach(o -> {
				String title = o.path("title").asText("").strip(), order = o.path("order").asText("").strip();
				if (!title.isEmpty() && !order.isEmpty() && options.size() < 3) options.add(Map.of("title", cut(title, 20), "order", cut(order, 120)));
			});
			String read = n.path("read").asText("").strip();
			if (options.size() >= 2 && !read.isEmpty() && !TextSafety.isToxic(read + options)) {
				return new Huddle(round, TextSafety.mask(cut(read, 160)), options, TextSafety.mask(cut(n.path("question").asText("").strip(), 100)), true);
			}
		} catch (AiException | IllegalArgumentException e) {
			log.info("[작전 회의] 규칙 기반 제안으로 대체: {}", e.getMessage());
		}
		return fallbackHuddle(c, side, round);
	}

	Huddle fallbackHuddle(TrialCase c, String side, int round) {
		List<String> facts = recordService.statementLines(c.getCaseId(), side).stream().filter(l -> l.startsWith("[")).map(l -> l.substring(l.indexOf(']') + 1).strip()).toList();
		List<Map<String, String>> options = new ArrayList<>();
		if (!facts.isEmpty()) options.add(Map.of("title", "사실로 밀기", "order", cut("\"" + facts.get(0) + "\"라는 점을 앞세워 주세요.", 120)));
		options.add(Map.of("title", "빈틈 찌르기", "order", "상대가 설명하지 못한 부분을 콕 집어 물어 주세요."));
		options.add(Map.of("title", "한발 물러서기", "order", "작은 부분은 인정하고, 서로 지킬 기준을 새로 정하자고 해 주세요."));
		return new Huddle(round, round == 1 ? "첫 변론이 끝났습니다. 다음은 반박이에요. 어디를 파고들까요?" : "이제 마지막 변론만 남았어요. 무엇으로 마무리할까요?",
				options, "진술서에 쓰지 못한 사실이 있으면 알려 주세요.", false);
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
		lines.stream().filter(l -> l.startsWith("[")).limit(round == 3 ? 2 : 3).forEach(l -> sb.append(l).append(l.endsWith(".") ? " " : ". "));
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
					.options(AiGateway.options(model, 0.3, 600)).call().content());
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

	/** 말풍선 줄 - 칸(400자)을 넘기면 줄 단위로 덜어 냅니다 (말이 중간에 잘리지 않도록). */
	static String lines(List<String> speech, int max) {
		StringBuilder sb = new StringBuilder();
		for (String s : speech) {
			String line = cut(s.replace('\n', ' '), 140);
			if (sb.length() + line.length() + 1 > max) break;
			if (!sb.isEmpty()) sb.append('\n');
			sb.append(line);
		}
		return sb.toString();
	}

	static List<String> firstSentences(String text, int n) {
		List<String> out = new ArrayList<>();
		for (String s : text.split("(?<=[.!?。])\\s+")) {
			if (!s.isBlank()) out.add(cut(s.strip(), 80));
			if (out.size() == n) break;
		}
		return out;
	}

	static String cut(String s, int max) {
		return s == null || s.length() <= max ? s : s.substring(0, max);
	}
}
