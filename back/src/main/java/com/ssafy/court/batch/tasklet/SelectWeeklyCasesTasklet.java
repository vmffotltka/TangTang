package com.ssafy.court.batch.tasklet;

import java.time.LocalDate;
import java.util.Comparator;
import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.dao.WeeklyReportDao;
import com.ssafy.court.batch.domain.WeeklyCase;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** 주간 판례집 Job - Step 1. 지난주 선고 사건 중 화제성(투표 + 흥미로움 x 2 + 댓글) 상위 5건 선정 */
@Slf4j
@Component
@RequiredArgsConstructor
public class SelectWeeklyCasesTasklet implements Tasklet {

	public static final int TOP = 5;

	private final WeeklyReportDao weeklyReportDao;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		LocalDate weekStart = StepSupport.dateParam(ctx, BatchKeys.WEEK_START);
		List<WeeklyCase> all = weeklyReportDao.findSentencedCases(weekStart.atStartOfDay(), weekStart.plusDays(7).atStartOfDay());
		List<Long> top = all.stream().sorted(Comparator.comparingInt(WeeklyCase::heat).reversed()).limit(TOP).map(WeeklyCase::getCaseId).toList();
		StepSupport.step(ctx).setReadCount(all.size());
		contribution.incrementWriteCount(top.size());
		StepSupport.put(ctx, BatchKeys.WEEKLY_CASE_IDS, StepSupport.csv(top));
		log.info("[주간 판례집] {} 주 선고 {}건 중 화제 사건 {}건 선정", weekStart, all.size(), top.size());
		return RepeatStatus.FINISHED;
	}
}
