package com.ssafy.court.batch.tasklet;

import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.ssafy.court.batch.domain.WeeklyCase;
import com.ssafy.court.batch.pdf.WeeklyReportPdfRenderer;
import com.ssafy.court.common.JsonUtil;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** 주간 판례집 Job - Step 3. HTML 템플릿을 Openhtmltopdf 로 PDF 변환 (F904) */
@Slf4j
@Component
@RequiredArgsConstructor
public class RenderWeeklyPdfTasklet implements Tasklet {

	private final WeeklyReportPdfRenderer renderer;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext ctx) throws Exception {
		Path json = Path.of(StepSupport.jobContext(ctx).getString(BatchKeys.WEEKLY_JSON));
		JsonNode data = JsonUtil.tree(Files.readString(json));
		List<WeeklyCase> cases = new ArrayList<>();
		for (JsonNode c : data.path("cases")) cases.add(JsonUtil.MAPPER.treeToValue(c, WeeklyCase.class));
		Path pdf = renderer.render(LocalDate.parse(data.path("weekStart").asText()), cases, data.path("overview").asText(),
				data.path("aiUsed").asBoolean());
		contribution.incrementWriteCount(1);
		StepSupport.put(ctx, BatchKeys.WEEKLY_PDF, pdf.getFileName().toString());
		log.info("[주간 판례집] PDF 생성 → {}", pdf);
		return RepeatStatus.FINISHED;
	}
}
