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
import com.ssafy.court.batch.domain.NewsSource;
import com.ssafy.court.batch.service.TodayCaseRegistrar;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.DebateService;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 오늘의 사건 Job - Step 4. 상위 1건을 공개 사건으로 등록 (F23)
 * AI 가 적합하다고 판단한(CONVERTED) 후보 중 논쟁 점수(debateScore)가 가장 높은 1건으로 공개 사건을 만들고
 * 1라운드 변론까지 진행합니다. 이후 라운드는 국선변호인 배정 Job 이 10분마다 이어 갑니다.
 * AI 없이 규칙으로만 만든 후보(REVIEW)는 자동 등록하지 않고 관리자 승인을 기다립니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class RegisterCaseTasklet implements Tasklet {

	private final NewsDao newsDao;
	private final TodayCaseRegistrar registrar;
	private final DebateService debateService;
	private final StepSupport support;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		LocalDate runDate = StepSupport.dateParam(ctx, BatchKeys.RUN_DATE);
		Optional<NewsSource> best = newsDao.findByStatus(runDate, "CONVERTED").stream()
				.max(Comparator.comparingInt((NewsSource n) -> n.getDebateScore() == null ? 0 : n.getDebateScore()));
		if (best.isEmpty()) {
			log.info("[오늘의 사건] 자동 등록할 후보가 없습니다 (관리자 검토 대기 {}건).", newsDao.findByStatus(runDate, "REVIEW").size());
			return RepeatStatus.FINISHED;
		}
		TrialCase tc = registrar.register(best.get());
		StepSupport.put(ctx, BatchKeys.REGISTERED_CASE_ID, tc.getCaseId());
		contribution.incrementWriteCount(1);
		log.info("[오늘의 사건] {} 「{}」 등록 (뉴스 #{}, 논쟁 점수 {})", tc.getCaseNo(), tc.getTitle(), best.get().getNewsId(), best.get().getDebateScore());

		try {
			debateService.advance(tc.getCaseId()); // 1라운드 모두진술
		} catch (RuntimeException e) {
			support.skip(ctx, "case#" + tc.getCaseId() + " 1라운드 변론", e); // 다음 10분 Job 이 다시 진행
		}
		return RepeatStatus.FINISHED;
	}
}
