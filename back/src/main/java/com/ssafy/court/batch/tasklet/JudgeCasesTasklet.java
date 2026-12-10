package com.ssafy.court.batch.tasklet;

import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.service.VerdictService;

import lombok.RequiredArgsConstructor;

/**
 * 판결 확정 Job - Step 2 (F24). AI 판결 요청 → 배심원 집계와 비교 → SENTENCED.
 * 실패하면 VerdictService 가 "휴정"으로 두고, 여기서는 skip 기록만 남깁니다. 다음 실행에서 다시 시도합니다.
 */
@Component
@RequiredArgsConstructor
public class JudgeCasesTasklet implements Tasklet {

	private final VerdictService verdictService;
	private final StepSupport support;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		List<Long> ids = StepSupport.ids(StepSupport.jobContext(ctx), BatchKeys.TARGET_CASE_IDS);
		int done = 0;
		for (Long id : ids) {
			try {
				verdictService.judge(id);
				done++;
			} catch (RuntimeException e) {
				support.skip(ctx, "case#" + id + " 휴정", e);
			}
		}
		StepSupport.step(ctx).setReadCount(ids.size());
		contribution.incrementWriteCount(done);
		return RepeatStatus.FINISHED;
	}
}
