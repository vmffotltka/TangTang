package com.ssafy.court.batch.dao;

import java.time.LocalDateTime;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

/** 배치 실행 기록 (batch_log) - Job 실행 결과와 skip 된 항목 */
@Mapper
public interface BatchLogDao {

	@Insert("""
			INSERT INTO batch_log (job_name, step_name, status, read_count, write_count, fail_count, message, started_at, ended_at)
			VALUES (#{job}, #{step}, #{status}, #{read}, #{write}, #{fail}, #{message}, #{startedAt}, #{endedAt})""")
	int insert(@Param("job") String job, @Param("step") String step, @Param("status") String status, @Param("read") long read,
			@Param("write") long write, @Param("fail") long fail, @Param("message") String message,
			@Param("startedAt") LocalDateTime startedAt, @Param("endedAt") LocalDateTime endedAt);
}
