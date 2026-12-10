package com.ssafy.court.dao;

import java.util.List;
import java.util.Map;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/** LLM 호출 기록 (NF08, NF09) · 관리자 대시보드 (F27) */
@Mapper
public interface LogDao {

	@Insert("INSERT INTO llm_call_log (agent, case_id, success, latency_ms, error) VALUES (#{agent}, #{caseId}, #{success}, #{latency}, #{error})")
	int insertLlmCall(@Param("agent") String agent, @Param("caseId") Long caseId, @Param("success") boolean success,
			@Param("latency") long latency, @Param("error") String error);

	@Select("SELECT COUNT(*) FROM llm_call_log WHERE case_id = #{caseId}")
	int countLlmCalls(long caseId);

	@Select("""
			SELECT agent, COUNT(*) AS calls, COALESCE(SUM(success = 0), 0) AS failures, ROUND(AVG(latency_ms)) AS avgLatency
			FROM llm_call_log GROUP BY agent ORDER BY calls DESC""")
	List<Map<String, Object>> llmStats();

	@Select("SELECT * FROM batch_log ORDER BY log_id DESC LIMIT #{limit}")
	List<Map<String, Object>> recentBatchLogs(int limit);
}
