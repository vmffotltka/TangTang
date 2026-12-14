package com.ssafy.court.batch.tasklet;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.ssafy.court.service.VerdictService;

import lombok.RequiredArgsConstructor;

/**
 * 판결 확정 Job - Step 2 (F24). AI 판결 요청 → 배심원 집계와 비교 → SENTENCED.
 * 마감이 겹친 재판이 많아도 줄줄이 기다리지 않도록 몇 건씩 동시에 판결합니다 (court.async.judge-threads).
 * 실패하면 VerdictService 가 "휴정"으로 두고, 여기서는 skip 기록만 남깁니다. 다음 실행에서 다시 시도합니다.
 */
@Component
@RequiredArgsConstructor
public class JudgeCasesTasklet implements Tasklet {

	private final VerdictService verdictService;
	private final StepSupport support;

	@Value("${court.async.judge-threads:4}")
	private int threads;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) throws InterruptedException {
		List<Long> ids = StepSupport.ids(StepSupport.jobContext(ctx), BatchKeys.TARGET_CASE_IDS);
		int done = 0;
		ExecutorService pool = Executors.newFixedThreadPool(Math.max(1, threads));
		try {
			Map<Long, Future<?>> results = new LinkedHashMap<>();
			for (Long id : ids) results.put(id, pool.submit(() -> verdictService.judge(id)));
			for (Map.Entry<Long, Future<?>> r : results.entrySet()) {
				try {
					r.getValue().get();
					done++;
				} catch (ExecutionException e) {
					support.skip(ctx, "case#" + r.getKey() + " 휴정", e.getCause() instanceof Exception cause ? cause : e);
				}
			}
		} finally {
			pool.shutdown();
		}
		StepSupport.step(ctx).setReadCount(ids.size());
		contribution.incrementWriteCount(done);
		return RepeatStatus.FINISHED;
	}
}
