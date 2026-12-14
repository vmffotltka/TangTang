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
		Statement s = ensureStatement(caseId, side);
		if (s.isConfirmed()) return "이미 확정된 진술서라 수정할 수 없습니다.";
		if (filledSlots(caseId, side).containsKey(key)) statementDao.deleteSlot(s.getStatementId(), key); // 빈 구간 잠금(교착) 방지
		StatementItem item = StatementItem.of("WANT".equals(key) ? "CLAIM" : "FACT", key, cut(TextSafety.mask(content.strip()), 480));
		item.setStatementId(s.getStatementId());
		item.setOrderNo(List.copyOf(SLOTS.keySet()).indexOf(key));
		statementDao.insertItem(item);
		return SLOTS.get(key) + " 항목을 저장했습니다. 남은 슬롯: " + String.join(", ", missingSlots(caseId, side));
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

	public List<String> missingSlots(long caseId, String side) {
		Map<String, String> filled = filledSlots(caseId, side);
		return SLOTS.keySet().stream().filter(k -> !filled.containsKey(k)).toList();
	}

	private static String cut(String s, int max) {
		return s.length() <= max ? s : s.substring(0, max);
	}
}
