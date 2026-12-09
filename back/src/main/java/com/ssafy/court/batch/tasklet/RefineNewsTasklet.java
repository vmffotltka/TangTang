package com.ssafy.court.batch.tasklet;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.dao.NewsDao;
import com.ssafy.court.batch.domain.NewsSource;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 오늘의 사건 Job - Step 2. 가공 후 저장 (F902)
 * 1) 광고 · 정치 · 사건사고 · 주제 무관 기사 제거  2) 최근 7일 채택 기사와 제목이 겹치면 중복 제거
 * 3) 생활 키워드 적합도 상위 N건만 기사 본문을 Jsoup 으로 받아 정제(바이라인 · 이메일 · 저작권 문구 제거)
 * 4) 본문이 너무 짧으면 "본문 부족"으로 제외, 통과한 기사는 FILTERED 로 저장하고 id 를 다음 Step 으로 넘깁니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class RefineNewsTasklet implements Tasklet {

	private final NewsDao newsDao;
	private final NewsCrawler crawler;

	@Value("${batch.today-case.max-candidates:6}")
	private int maxCandidates;
	@Value("${batch.today-case.min-body-length:120}")
	private int minBodyLength;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		LocalDate runDate = StepSupport.dateParam(ctx, BatchKeys.RUN_DATE);
		List<NewsSource> collected = newsDao.findByStatus(runDate, "COLLECTED");
		List<String> seen = new ArrayList<>(newsDao.recentAcceptedTitles(runDate.minusDays(7)));
		List<NewsSource> passed = new ArrayList<>();
		int rejected = 0;
		for (NewsSource n : collected) {
			String reason = NewsRules.rejectReason(n.getTitle(), n.getSummary());
			if (reason == null && NewsRules.isDuplicate(n.getTitle(), seen)) reason = "중복";
			if (reason != null) {
				newsDao.reject(n.getNewsId(), reason);
				rejected++;
				continue;
			}
			n.setRelevance(NewsRules.relevance(n.getTitle() + " " + n.getSummary()));
			seen.add(n.getTitle());
			passed.add(n);
		}
		passed.sort(Comparator.comparingInt(NewsSource::getRelevance).reversed());

		List<Long> filtered = new ArrayList<>();
		for (NewsSource n : passed) {
			if (filtered.size() >= maxCandidates) {
				newsDao.reject(n.getNewsId(), "우선순위 밖");
				rejected++;
				continue;
			}
			String body = NewsRules.cleanBody(crawler.fetchBody(n.getUrl()));
			if (body.length() < minBodyLength) body = NewsRules.cleanBody(n.getSummary()); // 본문을 못 받으면 RSS 요약
			if (body.length() < minBodyLength) {
				newsDao.reject(n.getNewsId(), "본문 부족");
				rejected++;
				continue;
			}
			newsDao.markFiltered(n.getNewsId(), NewsRules.mainKeyword(n.getTitle() + " " + body), body);
			filtered.add(n.getNewsId());
		}
		StepSupport.step(ctx).setReadCount(collected.size());
		StepSupport.step(ctx).setFilterCount(rejected);
		contribution.incrementWriteCount(filtered.size());
		StepSupport.put(ctx, BatchKeys.FILTERED_IDS, StepSupport.csv(filtered));
		log.info("[오늘의 사건] 정제: {}건 중 {}건 통과, {}건 제외", collected.size(), filtered.size(), rejected);
		return RepeatStatus.FINISHED;
	}
}
