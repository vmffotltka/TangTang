package com.ssafy.court.batch.tasklet;

import java.time.LocalDateTime;
import java.util.List;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.DebateService;

import lombok.RequiredArgsConstructor;

/** 국선변호인 배정 Job - Step 2. 라운드 간격이 지난 변론 중 사건의 다음 라운드 진행 (F09) */
@Component
@RequiredArgsConstructor
public class AdvanceDebateTasklet implements Tasklet {

	private final CaseDao caseDao;
	private final DebateService debateService;
	private final StepSupport support;

	@Value("${court.trial.round-interval-minutes:10}")
	private int intervalMinutes;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		List<TrialCase> targets = caseDao.findStaleDebates(LocalDateTime.now().minusMinutes(intervalMinutes));
		int done = 0;
		for (TrialCase c : targets) {
			try {
				if (debateService.advance(c.getCaseId())) done++;
			} catch (RuntimeException e) {
				support.skip(ctx, "case#" + c.getCaseId(), e);
			}
		}
		StepSupport.step(ctx).setReadCount(targets.size());
		contribution.incrementWriteCount(done);
		return RepeatStatus.FINISHED;
	}
}
