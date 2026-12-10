package com.ssafy.court.batch.tasklet;

import java.nio.file.Path;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.ai.WeeklyReportWriter;
import com.ssafy.court.batch.dao.WeeklyReportDao;
import com.ssafy.court.batch.domain.WeeklyCase;
import com.ssafy.court.batch.pdf.DatasetExporter;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * 주간 판례집 Job - Step 2. AI 가 판결 요지와 "이번 주 민심" 총평 작성 (F903)
 * 결과는 JSON 파일로 남기고 경로만 다음 Step 으로 넘깁니다 (ExecutionContext 에 큰 데이터를 넣지 않음).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class SummarizeWeeklyTasklet implements Tasklet {

	private final WeeklyReportDao weeklyReportDao;
	private final WeeklyReportWriter writer;
	private final DatasetExporter exporter;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) throws Exception {
		LocalDate weekStart = StepSupport.dateParam(ctx, BatchKeys.WEEK_START);
		List<Long> ids = StepSupport.ids(StepSupport.jobContext(ctx), BatchKeys.WEEKLY_CASE_IDS);
		Map<Long, WeeklyCase> byId = new LinkedHashMap<>();
		weeklyReportDao.findSentencedCases(weekStart.atStartOfDay(), weekStart.plusDays(7).atStartOfDay()).forEach(c -> byId.put(c.getCaseId(), c));
		List<WeeklyCase> cases = new ArrayList<>();
		for (Long id : ids) if (byId.containsKey(id)) cases.add(byId.get(id));

		WeeklyReportWriter.Result result = writer.write(cases);
		Map<String, Object> data = new LinkedHashMap<>();
		data.put("weekStart", weekStart.toString());
		data.put("overview", result.overview());
		data.put("aiUsed", result.aiUsed());
		data.put("message", result.message());
		data.put("cases", cases);
		Path json = exporter.exportJson("weekly-precedents-" + weekStart.format(DateTimeFormatter.BASIC_ISO_DATE) + ".json", data);
		StepSupport.step(ctx).setReadCount(cases.size());
		contribution.incrementWriteCount(cases.size());
		StepSupport.put(ctx, BatchKeys.WEEKLY_JSON, json.toString());
		log.info("[주간 판례집] 요지 작성 - {} ({})", result.aiUsed() ? "AI" : "규칙 기반", result.message());
		return RepeatStatus.FINISHED;
	}
}
