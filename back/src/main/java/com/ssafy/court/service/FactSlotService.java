package com.ssafy.court.service;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.StatementItem;

import lombok.RequiredArgsConstructor;

/**
 * 상담 슬롯 (언제, 누가, 무엇을, 상대의 말, 원하는 결과) - 상담 변호사의 saveFact Tool 이 여기에 저장합니다.
 * 저장한 사실은 진술서 초안의 항목이 되고, 상담실 화면의 "수집된 사실 체크리스트"가 됩니다.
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

	private final StatementDao statementDao;
	private final CaseDao caseDao;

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
		if ("QUOTE".equals(key) && clientsOwnWords(content, knownRelation(caseId))) {
			// 의뢰인 본인이 한 말을 "상대의 말"에 넣으면 변론에서 누가 한 말인지 뒤집힙니다 (실제로 있었던 일).
			String what = filledSlots(caseId, side).get("WHAT");
			key = "WHAT";
			content = what == null ? content : what + " " + content;
			note = "의뢰인 본인이 한 말이라 '무엇을'에 합쳐 저장했습니다. ";
		}
		Statement s = ensureStatement(caseId, side);
		if (s.isConfirmed()) return "이미 확정된 진술서라 수정할 수 없습니다.";
		if ("WHAT".equals(key) && note.isEmpty()) content = accumulate(filledSlots(caseId, side).get("WHAT"), content);
		if (filledSlots(caseId, side).containsKey(key)) statementDao.deleteSlot(s.getStatementId(), key); // 빈 구간 잠금(교착) 방지
		StatementItem item = StatementItem.of("WANT".equals(key) ? "CLAIM" : "FACT", key, cut(TextSafety.mask(content.strip()), 480));
		item.setStatementId(s.getStatementId());
		item.setOrderNo(List.copyOf(SLOTS.keySet()).indexOf(key));
		statementDao.insertItem(item);
		return note + SLOTS.get(key) + " 항목을 저장했습니다. 남은 슬롯: " + String.join(", ", missingSlots(caseId, side));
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
		return before.strip() + " " + now.strip();
	}

	/** "말하지 않았음", "모름" 같은 빈 사실 - 저장하면 진술서에 의미 없는 줄이 생깁니다. */
	private static final java.util.regex.Pattern UNSAID = java.util.regex.Pattern.compile("말하지 않았|언급하지 않았|알 수 없|확인되지 않|기억나지 않음|모름");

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
		return SLOTS.keySet().stream().filter(k -> !filled.containsKey(k) && !("WHO".equals(k) && relationKnown)).toList();
	}

	private static String cut(String s, int max) {
		return s.length() <= max ? s : s.substring(0, max);
	}
}
