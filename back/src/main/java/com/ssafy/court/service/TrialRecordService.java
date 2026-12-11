package com.ssafy.court.service;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.stereotype.Service;

import com.ssafy.court.common.ApiException;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.dao.ArgumentDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Argument;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.StatementItem;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;

/**
 * 사건 기록 조회 - 에이전트 Tool 과 Planner 가 공유하는 읽기 전용 서비스 (Tool 은 로직 없이 여기에 위임).
 * 판사에게 줄 때는 원고 · 피고를 A/B 로 익명화하고 제시 순서를 섞습니다 (NF02).
 */
@Service
@RequiredArgsConstructor
public class TrialRecordService {

	public static final List<String> ROUND_NAMES = List.of("", "모두진술", "반박", "최종변론");

	private final CaseDao caseDao;
	private final StatementDao statementDao;
	private final ArgumentDao argumentDao;

	public TrialCase requireCase(long caseId) {
		TrialCase c = caseDao.findById(caseId);
		if (c == null) throw ApiException.notFound("사건");
		return c;
	}

	/** Caller must own a transaction; serialize preparation writes against deletion and closure. */
	public TrialCase lockPreparingCase(long caseId) {
		TrialCase c = caseDao.lockById(caseId);
		if (c == null) throw ApiException.notFound("사건");
		if (!List.of("FILED", "CONSULTING").contains(c.getStatus())) throw ApiException.conflict("상담·진술서 준비 단계가 끝난 재판입니다.");
		return c;
	}

	/** All HTTP reads of party cases pass through this gate; agent-internal reads remain separate. */
	public TrialCase requireReadableCase(long caseId, AuthMember viewer) {
		TrialCase c = requireCase(caseId);
		boolean admin = viewer != null && viewer.isAdmin();
		if (c.isBlinded() && !admin) throw ApiException.forbidden("신고 처리로 가려진 사건입니다.");
		if (!c.isPublicCase() && !admin && (viewer == null || !c.isParty(viewer.memberId())))
			throw ApiException.forbidden("본인의 재판 입장번호와 비밀번호로 입장하세요.");
		return c;
	}

	public Map<String, Object> caseSummary(long caseId) {
		TrialCase c = requireCase(caseId);
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("caseNo", c.getCaseNo());
		m.put("title", c.getTitle());
		m.put("category", c.getCategory());
		m.put("summary", c.getSummary());
		m.put("status", c.getStatus());
		m.put("type", c.isPublicCase() ? "공개 사건(오늘의 사건)" : "당사자 사건");
		return m;
	}

	public Statement statementWithItems(long caseId, String side) {
		Statement s = statementDao.find(caseId, side);
		if (s != null) s.setItems(statementDao.findItems(s.getStatementId()));
		return s;
	}

	/** 진술서를 "[사실1] ..." 처럼 번호 붙인 줄 목록으로 - 변론에서 항목 번호를 인용하게 합니다. */
	public List<String> statementLines(long caseId, String side) {
		Statement s = statementWithItems(caseId, side);
		List<String> lines = new ArrayList<>();
		if (s == null) return lines;
		Map<String, Integer> counters = new LinkedHashMap<>();
		for (StatementItem item : s.getItems()) {
			int no = counters.merge(item.getItemType(), 1, Integer::sum);
			lines.add("[" + typeLabel(item.getItemType()) + no + "] " + item.getContent());
		}
		if (s.isPublicDefender()) lines.add(0, "(이 진술서는 상대가 응하지 않아 AI 국선변호인이 원고 진술을 바탕으로 작성했습니다)");
		return lines;
	}

	public List<Argument> arguments(long caseId) {
		return argumentDao.findByCase(caseId);
	}

	/** 변론 기록을 라운드 순서로 - aliases 가 있으면 P/D 대신 A/B 로 표기 */
	public List<Map<String, Object>> argumentView(long caseId, Map<String, String> aliases) {
		List<Map<String, Object>> list = new ArrayList<>();
		for (Argument a : argumentDao.findByCase(caseId)) {
			Map<String, Object> m = new LinkedHashMap<>();
			m.put("round", a.getRound() + "라운드 " + ROUND_NAMES.get(a.getRound()));
			m.put("speaker", aliases == null ? sideLabel(a.getSide()) : "당사자 " + aliases.get(a.getSide()));
			m.put("content", a.getContent());
			list.add(m);
		}
		return list;
	}

	public static String typeLabel(String type) {
		return switch (type) {
		case "FACT" -> "사실";
		case "CLAIM" -> "주장";
		case "EVIDENCE" -> "증거";
		default -> type;
		};
	}

	public static String sideLabel(String side) {
		return "P".equals(side) ? "원고" : "D".equals(side) ? "피고" : side;
	}

	public static String opposite(String side) {
		return "P".equals(side) ? "D" : "P";
	}
}
