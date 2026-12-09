package com.ssafy.court.batch.tasklet;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepExecution;
import org.springframework.batch.infrastructure.item.ExecutionContext;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.dao.BatchLogDao;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Tasklet 공통 - JobParameter 읽기, Step 간 데이터 전달, 실패 항목 skip 기록.
 * 항목 하나가 실패해도 Step 전체를 멈추지 않고 skip 한 뒤 batch_log 에 남깁니다 (AI 호출은 AiGateway 가 이미 3회 재시도).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class StepSupport {

	private final BatchLogDao batchLogDao;

	public static StepExecution step(ChunkContext ctx) {
		return ctx.getStepContext().getStepExecution();
	}

	public static LocalDate dateParam(ChunkContext ctx, String key) {
		LocalDate d = step(ctx).getJobExecution().getJobParameters().getLocalDate(key);
		return d == null ? LocalDate.now() : d;
	}

	/** 이 Step 의 ExecutionContext 에 넣으면 Step 이 끝날 때 Job ExecutionContext 로 올라갑니다. */
	public static void put(ChunkContext ctx, String key, Object value) {
		step(ctx).getExecutionContext().put(key, value);
	}

	/** 앞 Step 이 올려 둔 값 */
	public static ExecutionContext jobContext(ChunkContext ctx) {
		return step(ctx).getJobExecution().getExecutionContext();
	}

	public static List<Long> ids(ExecutionContext jobCtx, String key) {
		String csv = jobCtx.containsKey(key) ? jobCtx.getString(key) : "";
		if (csv.isBlank()) return List.of();
		return Arrays.stream(csv.split(",")).map(Long::parseLong).toList();
	}

	public static String csv(List<Long> ids) {
		return ids.stream().map(String::valueOf).collect(Collectors.joining(","));
	}

	public void skip(ChunkContext ctx, String item, Exception e) {
		StepExecution step = step(ctx);
		String job = step.getJobExecution().getJobInstance().getJobName();
		String message = (item + " - " + e.getMessage());
		if (message.length() > 480) message = message.substring(0, 480);
		log.warn("[{}:{}] skip {}", job, step.getStepName(), message);
		batchLogDao.insert(job, step.getStepName(), "SKIPPED", 1, 0, 1, message, LocalDateTime.now(), LocalDateTime.now());
		ExecutionContext ec = step.getExecutionContext();
		ec.putInt(BatchKeys.FAIL_COUNT, ec.getInt(BatchKeys.FAIL_COUNT, 0) + 1);
	}
}
