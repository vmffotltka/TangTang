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

import lombok.RequiredArgsConstructor;

/** 판결 확정 Job - Step 1. 투표 마감된 DELIBERATING 사건과 휴정(재시도) 사건 조회 → 다음 Step 으로 id 전달 */
@Component
@RequiredArgsConstructor
public class FindVerdictTargetsTasklet implements Tasklet {

	private final CaseDao caseDao;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		List<Long> ids = caseDao.findVerdictTargets(LocalDateTime.now()).stream().map(TrialCase::getCaseId).toList();
		StepSupport.step(ctx).setReadCount(ids.size());
		StepSupport.put(ctx, BatchKeys.TARGET_CASE_IDS, StepSupport.csv(ids));
		return RepeatStatus.FINISHED;
	}
}
