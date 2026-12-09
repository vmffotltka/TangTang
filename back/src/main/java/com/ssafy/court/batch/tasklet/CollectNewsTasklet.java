package com.ssafy.court.batch.tasklet;

import java.time.LocalDate;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.dao.NewsDao;
import com.ssafy.court.batch.domain.NewsSource;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 오늘의 사건 Job - Step 1. 뉴스 RSS 수집 (F901)
 * 언론사 사회면 RSS 를 Jsoup 으로 읽어 news_source 에 COLLECTED 로 저장합니다. 이미 본 URL(url_hash)은 건너뜁니다.
 * RSS 하나가 실패해도 나머지는 계속 수집하고, 실패한 피드는 batch_log 에 skip 으로 남깁니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class CollectNewsTasklet implements Tasklet {

	private final NewsCrawler crawler;
	private final NewsDao newsDao;
	private final StepSupport support;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) {
		LocalDate runDate = StepSupport.dateParam(ctx, BatchKeys.RUN_DATE);
		int read = 0, saved = 0;
		for (NewsCrawler.Feed feed : crawler.feeds()) {
			try {
				for (NewsSource n : crawler.readFeed(feed, runDate)) {
					read++;
					saved += newsDao.insertIgnore(n);
				}
			} catch (Exception e) {
				support.skip(ctx, "RSS " + feed.press(), e);
			}
		}
		StepSupport.step(ctx).setReadCount(read);
		contribution.incrementWriteCount(saved);
		StepSupport.put(ctx, BatchKeys.COLLECTED_COUNT, saved);
		log.info("[오늘의 사건] 수집 {}건 중 새 기사 {}건 저장 ({}개 피드)", read, saved, crawler.feeds().size());
		return RepeatStatus.FINISHED;
	}
}
