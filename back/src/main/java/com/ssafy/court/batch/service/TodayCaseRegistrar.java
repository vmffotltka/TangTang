package com.ssafy.court.batch.service;

import org.springframework.stereotype.Component;

import com.ssafy.court.batch.dao.NewsDao;
import com.ssafy.court.batch.domain.IssueCandidate;
import com.ssafy.court.batch.domain.NewsSource;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.StatementItem;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.CaseService;
import com.ssafy.court.service.FactSlotService;

import lombok.RequiredArgsConstructor;

/**
 * 논쟁 후보(뉴스) → 공개 사건(PUBLIC) 등록. 오늘의 사건 Job 의 registerCaseStep 과 관리자 승인 API 가 함께 씁니다.
 * 양측 진술서(원고 · 피고 입장)를 확정 상태로 만들어 바로 변론에 들어갈 수 있게 합니다.
 */
@Component
@RequiredArgsConstructor
public class TodayCaseRegistrar {

	private final NewsDao newsDao;
	private final CaseDao caseDao;
	private final StatementDao statementDao;
	private final CaseService caseService;
	private final FactSlotService factSlotService;

	public TrialCase register(NewsSource news) {
		IssueCandidate c = JsonUtil.read(news.getIssueCandidate(), IssueCandidate.class);
		TrialCase tc = new TrialCase();
		tc.setTitle(c.title());
		tc.setCategory(CaseService.CATEGORIES.contains(c.category()) ? c.category() : "생활");
		tc.setSummary(c.summary());
		tc.setType("PUBLIC");
		tc.setStatus("ARGUING");
		tc.setSourceNewsId(news.getNewsId());
		caseDao.insert(tc);
		caseService.assignCaseNo(tc);
		saveStatement(tc.getCaseId(), "P", c.plaintiffClaim(), c.summary());
		saveStatement(tc.getCaseId(), "D", c.defendantClaim(), c.summary());
		newsDao.markRegistered(news.getNewsId());
		return tc;
	}

	private void saveStatement(long caseId, String side, String claim, String fact) {
		Statement s = factSlotService.ensureStatement(caseId, side);
		StatementItem f = StatementItem.of("FACT", null, fact);
		f.setStatementId(s.getStatementId());
		statementDao.insertItem(f);
		StatementItem cl = StatementItem.of("CLAIM", null, claim);
		cl.setStatementId(s.getStatementId());
		cl.setOrderNo(1);
		statementDao.insertItem(cl);
		statementDao.confirm(s.getStatementId());
	}
}
