package com.ssafy.court.batch.tasklet;

import java.time.LocalDateTime;
import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.DebateService;
import com.ssafy.court.service.StatementService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 국선변호인 배정 Job - Step 1 (F10)
 * 응답 기한(24시간)이 지난 사건을 찾아 피고 측을 AI 국선변호인으로 지정하고 1라운드 변론을 시작합니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class AssignDefenderTasklet implements Tasklet {

	private final CaseDao caseDao;
	private final StatementService statementService;
	private final DebateService debateService;
	private final StepSupport support;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		List<TrialCase> targets = caseDao.findDefenderTargets(LocalDateTime.now());
		int done = 0;
		for (TrialCase c : targets) {
			try {
				statementService.assignPublicDefender(c);
				debateService.advance(c.getCaseId());
				done++;
				log.info("[국선변호인] {} 피고 미응답 → AI 국선변호인 배정, 변론 시작", c.getCaseNo());
			} catch (RuntimeException e) {
				support.skip(ctx, "case#" + c.getCaseId(), e);
			}
		}
		StepSupport.step(ctx).setReadCount(targets.size());
		contribution.incrementWriteCount(done);
		return RepeatStatus.FINISHED;
	}
}
