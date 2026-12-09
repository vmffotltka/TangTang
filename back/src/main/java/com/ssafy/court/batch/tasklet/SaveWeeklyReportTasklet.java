package com.ssafy.court.batch.tasklet;

import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.batch.dao.WeeklyReportDao;
import com.ssafy.court.batch.domain.WeeklyReport;
import com.ssafy.court.common.JsonUtil;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** 주간 판례집 Job - Step 4. 파일 경로와 생성 이력 저장 (같은 주를 다시 만들면 덮어씀) */
@Slf4j
@Component
@RequiredArgsConstructor
public class SaveWeeklyReportTasklet implements Tasklet {

	private final WeeklyReportDao weeklyReportDao;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) throws Exception {
		var jobCtx = StepSupport.jobContext(ctx);
		JsonNode data = JsonUtil.tree(Files.readString(Path.of(jobCtx.getString(BatchKeys.WEEKLY_JSON))));
		WeeklyReport r = new WeeklyReport();
		r.setWeekStart(LocalDate.parse(data.path("weekStart").asText()));
		r.setPdfPath(jobCtx.getString(BatchKeys.WEEKLY_PDF));
		r.setCaseCount(data.path("cases").size());
		r.setOverview(data.path("overview").asText());
		r.setAiUsed(data.path("aiUsed").asBoolean());
		weeklyReportDao.upsert(r);
		contribution.incrementWriteCount(1);
		log.info("[주간 판례집] {} 주 판례집 저장 ({})", r.getWeekStart(), r.getPdfPath());
		return RepeatStatus.FINISHED;
	}
}
