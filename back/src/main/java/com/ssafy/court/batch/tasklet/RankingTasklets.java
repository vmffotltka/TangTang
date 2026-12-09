package com.ssafy.court.batch.tasklet;

import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.PrecedentService;
import com.ssafy.court.service.RankingService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 랭킹 정산 Job 의 4개 Step (F21, F22, F15)
 * 1) 선고 사건 기준 배심원 Elo 갱신  2) 사건 · 의견 Wilson score 재계산  3) 카테고리별 AI vs 민심 일치율  4) 판례 TF-IDF 벡터 재생성
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class RankingTasklets {

	private final CaseDao caseDao;
	private final RankingService rankingService;
	private final PrecedentService precedentService;
	private final StepSupport support;

	public Tasklet elo() {
		return (contribution, ctx) -> {
			List<TrialCase> cases = caseDao.findSentencedWithoutElo();
			int jurors = 0;
			for (TrialCase c : cases) {
				try {
					jurors += rankingService.settleElo(c);
				} catch (RuntimeException e) {
					support.skip(ctx, "case#" + c.getCaseId(), e);
				}
			}
			StepSupport.step(ctx).setReadCount(cases.size());
			contribution.incrementWriteCount(jurors);
			log.info("[랭킹 정산] Elo: 사건 {}건, 배심원 {}명 갱신", cases.size(), jurors);
			return RepeatStatus.FINISHED;
		};
	}

	public Tasklet wilson() {
		return (contribution, ctx) -> {
			contribution.incrementWriteCount(rankingService.recomputeWilson());
			return RepeatStatus.FINISHED;
		};
	}

	public Tasklet matchRate() {
		return (contribution, ctx) -> {
			contribution.incrementWriteCount(rankingService.refreshMatchStats());
			return RepeatStatus.FINISHED;
		};
	}

	public Tasklet precedentVectors() {
		return (contribution, ctx) -> {
			int n = precedentService.rebuild();
			contribution.incrementWriteCount(n);
			log.info("[랭킹 정산] 판례 벡터 {}건 재생성", n);
			return RepeatStatus.FINISHED;
		};
	}
}
