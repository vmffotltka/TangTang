package com.ssafy.court.batch.tasklet;

import java.time.LocalDate;
import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.ai.IssueConverter;
import com.ssafy.court.batch.dao.NewsDao;
import com.ssafy.court.batch.domain.IssueCandidate;
import com.ssafy.court.batch.domain.NewsSource;
import com.ssafy.court.common.JsonUtil;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 오늘의 사건 Job - Step 3. AI 요약 · 변환 (F903)
 * 앞 Step 이 넘긴 기사마다 생성형 AI 가 "양쪽 입장이 갈리는 생활 논쟁" 후보(JSON)를 만들고 DB 에 업데이트합니다.
 * AI 호출 실패(3회 재시도 후)는 해당 기사만 FAILED 로 두고 skip, batch_log 에 남깁니다.
 * AI 를 쓸 수 없는 환경에서는 규칙 기반 후보를 REVIEW(관리자 검토 대기)로 저장합니다. 키워드 규칙만으로는
 * 실제 피해자가 있는 무거운 사건을 가려낼 수 없어서, 사람이 확인하기 전에는 공개 사건으로 올리지 않습니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class ConvertIssueTasklet implements Tasklet {

	private final NewsDao newsDao;
	private final IssueConverter converter;
	private final StepSupport support;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		LocalDate runDate = StepSupport.dateParam(ctx, BatchKeys.RUN_DATE);
		List<Long> ids = StepSupport.ids(StepSupport.jobContext(ctx), BatchKeys.FILTERED_IDS);
		List<NewsSource> targets = newsDao.findByStatus(runDate, "FILTERED").stream().filter(n -> ids.contains(n.getNewsId())).toList();
		int converted = 0;
		for (NewsSource n : targets) {
			n.setRelevance(NewsRules.relevance(n.getTitle(), n.getSummary()));
			try {
				if (!converter.isAiAvailable()) {
					IssueCandidate c = converter.fallback(n);
					newsDao.saveCandidate(n.getNewsId(), "REVIEW", JsonUtil.write(c), c.debateScore());
					continue;
				}
				IssueCandidate c = converter.convert(n);
				if (c.suitable()) {
					newsDao.saveCandidate(n.getNewsId(), "CONVERTED", JsonUtil.write(c), c.debateScore());
					converted++;
				} else {
					newsDao.saveCandidate(n.getNewsId(), "REJECTED", JsonUtil.write(c), 0);
					newsDao.reject(n.getNewsId(), "AI: 논쟁 부적합");
				}
			} catch (RuntimeException e) {
				newsDao.fail(n.getNewsId(), "AI 실패");
				support.skip(ctx, "news#" + n.getNewsId(), e);
			}
		}
		StepSupport.step(ctx).setReadCount(targets.size());
		contribution.incrementWriteCount(converted);
		StepSupport.put(ctx, BatchKeys.CONVERTED_COUNT, converted);
		log.info("[오늘의 사건] AI 변환: {}건 중 논쟁 후보 {}건", targets.size(), converted);
		return RepeatStatus.FINISHED;
	}
}
