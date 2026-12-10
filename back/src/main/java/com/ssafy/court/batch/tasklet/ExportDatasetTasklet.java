package com.ssafy.court.batch.tasklet;

import java.nio.file.Path;
import java.time.LocalDate;
import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.dao.NewsDao;
import com.ssafy.court.batch.domain.NewsSource;
import com.ssafy.court.batch.pdf.DatasetExporter;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** 오늘의 사건 Job - Step 5. 오늘 수집 · 가공한 데이터셋을 CSV 로 내보내기 (제출용 · 재현용) */
@Slf4j
@Component
@RequiredArgsConstructor
public class ExportDatasetTasklet implements Tasklet {

	private final NewsDao newsDao;
	private final DatasetExporter exporter;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) throws Exception {
		LocalDate runDate = StepSupport.dateParam(ctx, BatchKeys.RUN_DATE);
		List<NewsSource> rows = newsDao.findByRunDate(runDate);
		Path file = exporter.exportNews(runDate, rows);
		contribution.incrementWriteCount(rows.size());
		StepSupport.put(ctx, BatchKeys.DATASET_FILE, file.getFileName().toString());
		log.info("[오늘의 사건] 데이터셋 {}건 → {}", rows.size(), file);
		return RepeatStatus.FINISHED;
	}
}
