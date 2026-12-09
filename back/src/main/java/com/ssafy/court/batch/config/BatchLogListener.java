package com.ssafy.court.batch.config;

import java.time.LocalDateTime;
import java.util.stream.Collectors;

import org.springframework.batch.core.job.JobExecution;
import org.springframework.batch.core.listener.JobExecutionListener;
import org.springframework.batch.core.step.StepExecution;
import org.springframework.stereotype.Component;

import com.ssafy.court.batch.dao.BatchLogDao;
import com.ssafy.court.batch.tasklet.BatchKeys;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/** Job 이 끝나면 Step 별 read · write · skip 수를 batch_log 에 남깁니다 (관리자 대시보드 F27). */
@Slf4j
@Component
@RequiredArgsConstructor
public class BatchLogListener implements JobExecutionListener {

	private final BatchLogDao batchLogDao;

	@Override
	public void afterJob(JobExecution job) {
		long read = 0, write = 0, fail = 0;
		for (StepExecution s : job.getStepExecutions()) {
			read += s.getReadCount();
			write += s.getWriteCount();
			fail += s.getExecutionContext().getInt(BatchKeys.FAIL_COUNT, 0);
		}
		String steps = job.getStepExecutions().stream()
				.map(s -> s.getStepName() + "=" + s.getStatus() + "(r" + s.getReadCount() + "/w" + s.getWriteCount() + ")")
				.collect(Collectors.joining(", "));
		String error = job.getAllFailureExceptions().stream().findFirst().map(e -> " | 오류: " + e.getMessage()).orElse("");
		String message = steps + error;
		if (message.length() > 490) message = message.substring(0, 490);
		batchLogDao.insert(job.getJobInstance().getJobName(), null, job.getStatus().toString(), read, write, fail, message,
				job.getStartTime() == null ? LocalDateTime.now() : job.getStartTime(), LocalDateTime.now());
		log.info("[배치] {} {} - {}", job.getJobInstance().getJobName(), job.getStatus(), message);
	}
}
