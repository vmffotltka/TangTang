package com.ssafy.court.batch.tasklet;

import java.time.LocalDate;
import java.util.Comparator;
import java.util.Optional;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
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
import com.ssafy.court.service.DebateService;
import com.ssafy.court.service.FactSlotService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 오늘의 사건 Job - Step 4. 상위 1건을 공개 사건으로 등록 (F23)
 * 논쟁 점수(debateScore)가 가장 높은 후보로 공개 사건을 만들고, 양측 진술서(원고 · 피고 입장)를 확정한 뒤
 * 1라운드 변론까지 진행합니다. 이후 라운드는 국선변호인 배정 Job 이 10분마다 이어 갑니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class RegisterCaseTasklet implements Tasklet {

	private final NewsDao newsDao;
	private final CaseDao caseDao;
	private final StatementDao statementDao;
	private final CaseService caseService;
	private final FactSlotService factSlotService;
	private final DebateService debateService;
	private final StepSupport support;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		LocalDate runDate = StepSupport.dateParam(ctx, BatchKeys.RUN_DATE);
		Optional<NewsSource> best = newsDao.findByStatus(runDate, "CONVERTED").stream()
				.max(Comparator.comparingInt((NewsSource n) -> n.getDebateScore() == null ? 0 : n.getDebateScore()));
		if (best.isEmpty()) {
			log.info("[오늘의 사건] 등록할 논쟁 후보가 없습니다.");
			return RepeatStatus.FINISHED;
		}
		NewsSource news = best.get();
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
		StepSupport.put(ctx, BatchKeys.REGISTERED_CASE_ID, tc.getCaseId());
		contribution.incrementWriteCount(1);
		log.info("[오늘의 사건] {} 「{}」 등록 (뉴스 #{}, 논쟁 점수 {})", tc.getCaseNo(), tc.getTitle(), news.getNewsId(), c.debateScore());

		try {
			debateService.advance(tc.getCaseId()); // 1라운드 모두진술
		} catch (RuntimeException e) {
			support.skip(ctx, "case#" + tc.getCaseId() + " 1라운드 변론", e); // 다음 10분 Job 이 다시 진행
		}
		return RepeatStatus.FINISHED;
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
