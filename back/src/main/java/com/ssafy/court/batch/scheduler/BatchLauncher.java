package com.ssafy.court.batch.scheduler;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.time.temporal.TemporalAdjusters;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.batch.core.job.Job;
import org.springframework.batch.core.job.JobExecution;
import org.springframework.batch.core.job.parameters.JobParameters;
import org.springframework.batch.core.job.parameters.JobParametersBuilder;
import org.springframework.batch.core.launch.JobExecutionAlreadyRunningException;
import org.springframework.batch.core.launch.JobInstanceAlreadyCompleteException;
import org.springframework.batch.core.launch.JobOperator;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.config.BatchJobsConfig;
import com.ssafy.court.batch.tasklet.BatchKeys;
import com.ssafy.court.common.ApiException;

import lombok.extern.slf4j.Slf4j;

/**
 * Job 실행 (스케줄러 · 관리자 API 공용) - JobOperator 로 동기 실행합니다.
 * 같은 날 같은 Job 이 두 번 돌지 않도록 날짜(runDate / weekStart / slot)를 identifying JobParameter 로 넣습니다.
 * 이미 끝난 JobInstance 를 다시 시작하면 JobInstanceAlreadyCompleteException 으로 건너뜁니다.
 * 관리자 수동 실행은 요청 시각을 더해 새 JobInstance 로 실행합니다.
 */
@Slf4j
@Component
public class BatchLauncher {

	public record Result(String job, Long executionId, String status, String message, Map<String, Object> context) {
	}

	private static final DateTimeFormatter SLOT_10M = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm");

	private final JobOperator jobOperator;
	private final Map<String, Job> jobs = new LinkedHashMap<>();

	public BatchLauncher(JobOperator jobOperator, List<Job> jobList) {
		this.jobOperator = jobOperator;
		jobList.forEach(j -> jobs.put(j.getName(), j));
	}

	public List<String> jobNames() {
		return List.copyOf(jobs.keySet());
	}

	/** 스케줄 실행 - 기본 JobParameters */
	public Result runScheduled(String jobName) {
		return run(jobName, defaultParams(jobName, null).addString(BatchKeys.TRIGGER, "schedule", false).toJobParameters());
	}

	/** 수동 실행 - date 를 주면 그 날짜(주간 판례집은 그 주 월요일) 기준 */
	public Result runManual(String jobName, LocalDate date) {
		JobParametersBuilder b = defaultParams(jobName, date).addString(BatchKeys.TRIGGER, "manual", false)
				.addLocalDateTime("requestedAt", LocalDateTime.now());
		return run(jobName, b.toJobParameters());
	}

	private JobParametersBuilder defaultParams(String jobName, LocalDate date) {
		LocalDate today = date == null ? LocalDate.now() : date;
		JobParametersBuilder b = new JobParametersBuilder();
		switch (jobName) {
		case BatchJobsConfig.TODAY_CASE, BatchJobsConfig.RANKING, BatchJobsConfig.LEGAL_CORPUS -> b.addLocalDate(BatchKeys.RUN_DATE, today);
		// 월요일 06:00 에 지난주(월~일) 판례집을 만듭니다. 수동 실행에 날짜를 주면 그 날짜가 속한 주.
		case BatchJobsConfig.WEEKLY_REPORT -> b.addLocalDate(BatchKeys.WEEK_START, date == null
				? today.minusWeeks(1).with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY))
				: today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY)));
		case BatchJobsConfig.PUBLIC_DEFENDER -> {
			LocalDateTime now = LocalDateTime.now();
			b.addString(BatchKeys.SLOT, now.truncatedTo(ChronoUnit.HOURS).plusMinutes(now.getMinute() / 10 * 10).format(SLOT_10M));
		}
		case BatchJobsConfig.VERDICT -> b.addString(BatchKeys.SLOT, LocalDateTime.now().truncatedTo(ChronoUnit.HOURS).format(SLOT_10M));
		default -> throw ApiException.notFound("Job " + jobName);
		}
		return b;
	}

	private synchronized Result run(String jobName, JobParameters params) {
		Job job = jobs.get(jobName);
		if (job == null) throw ApiException.notFound("Job " + jobName);
		try {
			JobExecution e = jobOperator.start(job, params);
			Map<String, Object> ctx = new LinkedHashMap<>();
			e.getExecutionContext().entrySet().forEach(en -> ctx.put(en.getKey(), en.getValue()));
			String desc = e.getExitStatus().getExitDescription();
			return new Result(jobName, e.getId(), e.getStatus().toString(), desc == null || desc.isBlank() ? "완료" : desc, ctx);
		} catch (JobInstanceAlreadyCompleteException e) {
			log.info("[배치] {} 이미 실행된 JobInstance - 건너뜀 ({})", jobName, params);
			return new Result(jobName, null, "SKIPPED", "같은 기준일에 이미 실행되었습니다.", Map.of());
		} catch (JobExecutionAlreadyRunningException e) {
			return new Result(jobName, null, "RUNNING", "이미 실행 중입니다.", Map.of());
		} catch (Exception e) {
			log.error("[배치] {} 실행 실패", jobName, e);
			return new Result(jobName, null, "FAILED", e.getMessage(), Map.of());
		}
	}
}
