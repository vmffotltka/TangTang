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
		return requirePreparing(c);
	}

	public TrialCase requirePreparing(TrialCase c) {
		if (!List.of("FILED", "CONSULTING").contains(c.getStatus())) throw ApiException.conflict("상담·진술서 준비 단계가 끝난 재판입니다.");
		return c;
	}

	/** All HTTP reads of party cases pass through this gate; agent-internal reads remain separate. */
	public TrialCase requireReadableCase(long caseId, AuthMember viewer) {
		return requireReadableCase(requireCase(caseId), viewer);
	}

	public TrialCase requireAccess(long caseId, AuthMember viewer) {
		return requireReadableCase(caseDao.findAccess(caseId), viewer);
	}

	TrialCase requireReadableCase(TrialCase c, AuthMember viewer) {
		if (c == null) throw ApiException.notFound("사건");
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
		if (c.getRelation() != null) m.put("relation", c.getRelation());
		m.put("status", c.getStatus());
		m.put("type", c.isNewsCase() ? "공개 사건(오늘의 사건)" : "당사자 사건");
		return m;
	}

	/**
	 * 당사자 한쪽(변호사 · 상담)에게 주는 사건 요약 - 한 줄 요약은 원고가 접수하며 쓴 글이라 피고 쪽에서 보면 상대의 주장입니다.
	 * 누구 시점의 글인지 함께 알려 피고 진술서에 원고 주장이 사실처럼 섞이지 않게 합니다.
	 */
	public Map<String, Object> caseSummaryFor(long caseId, String side) {
		Map<String, Object> m = caseSummary(caseId);
		boolean publicCase = "공개 사건(오늘의 사건)".equals(m.get("type"));
		if (!publicCase) {
			m.put("summaryNote", "P".equals(side)
					? "한 줄 요약은 의뢰인(원고)이 직접 쓴 글입니다. 요약 속 관계 호칭(예: 룸메이트)은 상대방을 가리킵니다."
					: "한 줄 요약은 상대방(원고)이 접수하며 쓴 주장입니다. 요약 속 관계 호칭(예: 룸메이트)은 의뢰인(피고) 본인을 가리키며, 요약 내용은 의뢰인이 인정한 사실이 아닙니다.");
		}
		return m;
	}

	public Statement statementWithItems(long caseId, String side) {
		Statement s = statementDao.find(caseId, side);
		if (s != null) s.setItems(statementDao.findItems(s.getStatementId()));
		return s;
	}

	/** 진술서를 "[사실1] ..." 처럼 번호 붙인 줄 목록으로 - 변론에서 항목 번호를 인용하게 합니다. */
	public List<String> statementLines(long caseId, String side) {
		return statementLines(statementWithItems(caseId, side));
	}

	public List<String> statementLines(Statement s) {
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

	/**
	 * 판사용 진술서 - 진술서는 "본인(의뢰인) · 상대방" 시점으로 쓰여 있어서, 익명화한 A/B 만 보면 누가 누구인지 헷갈립니다
	 * (실행 중 판사가 원고 진술의 "룸메이트가 미룬다"를 원고가 미룬다고 읽은 일이 있었습니다).
	 * 그래서 본인 · 상대방 · 원고 · 피고 같은 말을 모두 당사자 A/B 로 바꿔 한 가지 이름으로만 부르게 합니다.
	 */
	public List<String> statementLinesFor(long caseId, String side, Map<String, String> aliases) {
		return statementLines(caseId, side).stream().map(l -> anonymize(l, side, aliases)).toList();
	}

	/** 진술서 · 변론 문장의 당사자 호칭을 "당사자 A/B" 로 통일합니다. side 는 이 글을 쓴(대리한) 쪽입니다. */
	public static String anonymize(String text, String side, Map<String, String> aliases) {
		if (text == null || aliases == null) return text;
		String self = "당사자 " + aliases.get(side);
		String other = "당사자 " + aliases.get("P".equals(side) ? "D" : "P");
		return text.replace("상대방", other).replace("상대 측", other).replace("본인", self).replace("의뢰인", self)
				.replace("원고", "당사자 " + aliases.get("P")).replace("피고", "당사자 " + aliases.get("D"));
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
			m.put("content", aliases == null ? a.getContent() : anonymize(a.getContent(), a.getSide(), aliases));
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
