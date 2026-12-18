package com.ssafy.court.service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.ConsultDao;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.StatementItem;

import lombok.RequiredArgsConstructor;

/**
 * 상담 슬롯 (언제, 누가, 무엇을, 상대의 말, 원하는 결과) - 상담 변호사의 saveFact Tool 이 여기에 저장합니다.
 * 저장한 사실은 진술서 초안의 항목이 되고, 상담실 화면의 "수집된 사실 체크리스트"가 됩니다.
 *
 * <p>"상대의 말"은 선택 항목입니다. 필수였을 때 의뢰인이 "기억 안 나요"라고 해도 빈칸을 채우려고 같은 질문을 되풀이하거나,
 * 의뢰인이 지금 한 말("그냥 말도 섞기 싫습니다")을 상대의 말로 저장하는 일이 있었습니다 (2026-12-18 졸업식 상담).
 */
@Service
@RequiredArgsConstructor
public class FactSlotService {

	public static final Map<String, String> SLOTS = new LinkedHashMap<>();
	static {
		SLOTS.put("WHEN", "언제");
		SLOTS.put("WHO", "누가");
		SLOTS.put("WHAT", "무엇을");
		SLOTS.put("QUOTE", "상대의 말");
		SLOTS.put("WANT", "원하는 결과");
	}

	/** 비어 있어도 진술서를 만들 수 있는 슬롯 - 의뢰인이 기억하지 못하면 묻지 않고 넘어갑니다. */
	public static final java.util.Set<String> OPTIONAL = java.util.Set.of("QUOTE");

	private final StatementDao statementDao;
	private final CaseDao caseDao;
	private final ConsultDao consultDao;

	/** 진술서가 없으면 만들고 돌려줍니다. */
	@Transactional
	public Statement ensureStatement(long caseId, String side) {
		var trial = caseDao.lockById(caseId);
		if (trial == null || trial.isEnded()) throw ApiException.conflict("종료된 재판은 수정할 수 없습니다.");
		Statement s = statementDao.find(caseId, side);
		if (s == null) {
			s = new Statement();
			s.setCaseId(caseId);
			s.setSide(side);
			statementDao.insert(s);
		}
		return s;
	}

	@Transactional
	public String saveFact(long caseId, String side, String slot, String content) {
		var trial = caseDao.lockById(caseId);
		if (trial == null || trial.isFinished()) return "종료된 재판에는 상담 내용을 저장할 수 없습니다.";
		String key = slot == null ? "" : slot.strip().toUpperCase();
		if (!SLOTS.containsKey(key)) return "알 수 없는 슬롯입니다. WHEN, WHO, WHAT, QUOTE, WANT 중 하나를 쓰세요.";
		if (content == null || content.isBlank()) return "내용이 비어 있습니다.";
		if (UNSAID.matcher(content).find()) return "의뢰인이 말하지 않은 것은 저장하지 않습니다. 필요하면 물어보세요.";
		String note = "";
		if ("WANT".equals(key) && unstatedWish(content, clientWords(trial, side))) {
			return "저장하지 않았습니다. 의뢰인은 아직 원하는 결과를 말하지 않았습니다. 짐작해서 '~원하시는 거죠?'라고 하지 말고 '어떻게 되길 바라세요?'처럼 물어보세요.";
		}
		if ("QUOTE".equals(key) && unattributedClientWords(content, clientMessages(caseId, side))) {
			return "저장하지 않았습니다. '" + cut(content.strip(), 40) + "'은(는) 의뢰인이 지금 상담에서 한 말(감정 · 바람)이지 상대가 한 말이 아닙니다. "
					+ "'상대의 말'에는 의뢰인이 '상대가 ~라고 했다'고 밝힌 말만 넣습니다. 선택 항목이라 비워 둬도 됩니다. 바람이면 WANT 에 저장하세요.";
		}
		if ("QUOTE".equals(key) && clientsOwnWords(content, knownRelation(caseId))) {
			// 의뢰인 본인이 한 말을 "상대의 말"에 넣으면 변론에서 누가 한 말인지 뒤집힙니다 (실제로 있었던 일).
			String what = filledSlots(caseId, side).get("WHAT");
			key = "WHAT";
			content = what == null ? content : what + " " + content;
			note = "의뢰인 본인이 한 말이라 '무엇을'에 합쳐 저장했습니다. ";
		}
		Statement s = ensureStatement(caseId, side);
		if (s.isConfirmed()) return "이미 확정된 진술서라 수정할 수 없습니다.";
		// "무엇을" · "원하는 결과"는 대화가 이어지며 쌓입니다 - 재현 시험에서 "말도 섞기 싫다"가 "강력한 처벌을 원한다"를 덮어썼습니다
		if (("WHAT".equals(key) && note.isEmpty()) || "WANT".equals(key)) content = accumulate(filledSlots(caseId, side).get(key), content);
		if (filledSlots(caseId, side).containsKey(key)) statementDao.deleteSlot(s.getStatementId(), key); // 빈 구간 잠금(교착) 방지
		StatementItem item = StatementItem.of("WANT".equals(key) ? "CLAIM" : "FACT", key, cut(TextSafety.mask(content.strip()), 480));
		item.setStatementId(s.getStatementId());
		item.setOrderNo(List.copyOf(SLOTS.keySet()).indexOf(key));
		statementDao.insertItem(item);
		List<String> left = missingSlots(caseId, side);
		// 코드 이름(WHEN …)을 돌려주면 모델이 답변에 그대로 옮겨 써서("남은 항목은 WHEN과 WHO"), 한국어 이름만 씁니다
		return note + "'" + SLOTS.get(key) + "'을(를) 기록했습니다. " + (left.isEmpty()
				? "더 물어볼 필수 사실은 없습니다. 이미 안내했다면 같은 정리를 되풀이하지 말고 짧게 답하세요."
				: "아직 모르는 사실: " + left.stream().map(SLOTS::get).collect(java.util.stream.Collectors.joining(", ")));
	}

	/**
	 * "무엇을"은 대화가 이어질수록 쌓이는 항목이라, 모델이 새 사실만 넣어 덮어써도 앞 사실을 잃지 않게 이어 붙입니다.
	 * 새 내용이 앞 내용을 이미 담고 있으면(모델이 합쳐 보낸 경우) 그대로 씁니다.
	 */
	static String accumulate(String before, String now) {
		if (before == null || before.isBlank()) return now;
		String b = before.replaceAll("[\\s.,]", ""), n = now.replaceAll("[\\s.,]", "");
		if (n.contains(b)) return now;
		if (b.contains(n)) return before;
		String head = before.strip();
		return head + (head.matches(".*[.!?。]$") ? " " : ". ") + now.strip();
	}

	/** "말하지 않았음", "모름" 같은 빈 사실 - 저장하면 진술서에 의미 없는 줄이 생깁니다. */
	private static final java.util.regex.Pattern UNSAID = java.util.regex.Pattern.compile(
			"말하지 않았|언급하지 않았|언급되지 않|언급이 없|알 수 없|알려지지 않|확인되지 않|기억나지 않음|모름|구체적인 (날짜|시점|시기)[은는]");

	/** 바람을 나타내는 말 - 의뢰인 메시지에 하나도 없으면 "원하는 결과"는 모델의 짐작입니다 (비교 시험에서 "사과받고 싶다"를 지어냄). */
	private static final java.util.regex.Pattern WISH = java.util.regex.Pattern.compile(
			"원해|원합|원함|원하|원치|바라|바래|바람|했으면|좋겠|싶|사과|처벌|돌려받|돌려줘|돌려주|갚|받아야|그만|말았으면|않았으면|되면|됐으면|면 돼|면 됩니다|해 ?줘|해 ?주세요|하라고|생각이 없|요구");

	/** 원하는 결과를 의뢰인이 말한 적이 없는데 저장하려는지 - 의뢰인 말을 그대로 저장하는 경우(AI 없는 규칙 기반 상담)는 막지 않습니다. */
	static boolean unstatedWish(String content, List<String> clientMessages) {
		if (clientMessages.stream().anyMatch(m -> WISH.matcher(m).find())) return false;
		String c = normalize(content);
		return clientMessages.stream().noneMatch(m -> normalize(m).contains(c));
	}

	/**
	 * "상대의 말"에 들어온 내용이 사실은 의뢰인 본인의 말인지 - 주어가 의뢰인이거나("제가 ~라고 했다"),
	 * 상대에게 한 말("룸메이트에게 ~라고 말했다")이면서 의뢰인에게 한 말("저에게")이 아닌 경우.
	 */
	static boolean clientsOwnWords(String content, String relation) {
		String c = content.replace(" ", "");
		if (c.matches(".*(저에게|저한테|나에게|나한테|본인에게|본인한테|의뢰인에게|의뢰인한테).*")) return false;
		if (c.matches("^(제가|내가|저는|나는|본인이|본인은|의뢰인이|의뢰인은).*")) return true;
		String other = "상대방|상대" + (relation == null ? "" : "|" + java.util.regex.Pattern.quote(relation.replace(" ", "")));
		return c.matches(".*(" + other + ")(에게|한테).*(말했|했다|했어|약속).*");
	}

	/** 상대가 한 말임을 밝히는 말 - 인용 바로 뒤에 붙습니다 ("~라고 했어요", "~래요", "~하더라고요", "~그러길래") */
	private static final java.util.regex.Pattern ATTRIBUTION = java.util.regex.Pattern.compile(
			"^.{0,3}?(라고|이라고|라며|라면서|고했|고말|고하|고그러|래|대요|댔|랬|더라|그러|그랬|길래|면서|하며|라는|란말)");

	/**
	 * "상대의 말"로 저장하려는 내용이 의뢰인 메시지에 그대로 있는데, 바로 뒤에 "~라고 했다" 같은 말이 없으면
	 * 의뢰인이 지금 상담에서 한 말입니다. 모델이 끝을 조금 바꿔 저장하는 경우("싫습니다" → "싫다")도 잡으려고 끝 두 글자를 뺀 앞부분으로도 찾습니다.
	 * 상대의 말을 풀어 쓴 경우(메시지에 그대로 없음)는 막지 않습니다.
	 */
	static boolean unattributedClientWords(String content, List<String> clientMessages) {
		String q = normalize(content);
		if (q.length() < 4) return false;
		for (String probe : q.length() >= 6 ? List.of(q, q.substring(0, q.length() - 2)) : List.of(q)) {
			for (String message : clientMessages) {
				String m = normalize(message);
				int at = m.indexOf(probe);
				if (at < 0) continue;
				String after = m.substring(at + probe.length(), Math.min(m.length(), at + probe.length() + 10));
				return !ATTRIBUTION.matcher(after).find();
			}
		}
		return false;
	}

	private static String normalize(String s) {
		return s == null ? "" : s.replaceAll("[\\s'\"“”‘’「」『』.,!?~…·]", "");
	}

	/** 이 상담에서 의뢰인이 쓴 메시지 (방금 보낸 것 포함 - 상담 서비스가 AI 호출 전에 저장합니다) */
	private List<String> clientMessages(long caseId, String side) {
		return consultDao.findBySide(caseId, side).stream().filter(m -> "USER".equals(m.getRole())).map(m -> m.getContent()).toList();
	}

	/** 의뢰인이 한 말 전부 - 원고라면 사건 접수 때 직접 쓴 사건 요약도 포함합니다 (피고에게 요약은 상대의 글). */
	private List<String> clientWords(com.ssafy.court.domain.TrialCase trial, String side) {
		List<String> words = new java.util.ArrayList<>(clientMessages(trial.getCaseId(), side));
		if ("P".equals(side) && trial.getSummary() != null) words.add(trial.getSummary());
		return words;
	}

	/** 슬롯별 저장된 사실 (체크리스트) */
	public Map<String, String> filledSlots(long caseId, String side) {
		Map<String, String> filled = new LinkedHashMap<>();
		Statement s = statementDao.find(caseId, side);
		if (s == null) return filled;
		for (StatementItem item : statementDao.findItems(s.getStatementId())) {
			if (item.getSlot() != null) filled.put(item.getSlot(), item.getContent());
		}
		return filled;
	}

	/** 사건 접수 때 적은 상대와의 관계 - 이미 아는 "누가"라서 상담에서 다시 묻지 않습니다. */
	public String knownRelation(long caseId) {
		var c = caseDao.findById(caseId);
		String r = c == null ? null : c.getRelation();
		return r == null || r.isBlank() ? null : r.strip();
	}

	public List<String> missingSlots(long caseId, String side) {
		Map<String, String> filled = filledSlots(caseId, side);
		boolean relationKnown = knownRelation(caseId) != null;
		return SLOTS.keySet().stream()
				.filter(k -> !filled.containsKey(k) && !OPTIONAL.contains(k) && !("WHO".equals(k) && relationKnown)).toList();
	}

	private static String cut(String s, int max) {
		return s.length() <= max ? s : s.substring(0, max);
	}
}
