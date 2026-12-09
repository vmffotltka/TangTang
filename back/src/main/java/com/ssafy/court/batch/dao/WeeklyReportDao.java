package com.ssafy.court.batch.dao;

import java.time.LocalDateTime;
import java.util.List;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import com.ssafy.court.batch.domain.WeeklyCase;
import com.ssafy.court.batch.domain.WeeklyReport;

/** 주간 판례집 (F25) */
@Mapper
public interface WeeklyReportDao {

	/** 기간 안에 선고된 사건과 1심 판결문 · 화제성 지표 */
	@Select("""
			SELECT c.case_id, c.case_no, c.title, c.category, c.summary, c.up_count, c.sentenced_at,
			  vd.ruling, vd.order_text, vd.reason, vd.penalty, vd.cited_precedents, vd.jury_result, vd.jury_p, vd.jury_d, vd.jury_settle, vd.is_matched,
			  (SELECT COUNT(*) FROM jury_vote v WHERE v.case_id = c.case_id) AS vote_count,
			  (SELECT COUNT(*) FROM comment cm WHERE cm.target_type = 'CASE' AND cm.target_id = c.case_id AND cm.blinded = 0) AS comment_count
			FROM trial_case c JOIN verdict vd ON vd.case_id = c.case_id
			  AND vd.instance = (SELECT MAX(v2.instance) FROM verdict v2 WHERE v2.case_id = c.case_id)
			WHERE c.status = 'SENTENCED' AND c.blinded = 0 AND c.sentenced_at >= #{from} AND c.sentenced_at < #{to}""")
	List<WeeklyCase> findSentencedCases(@Param("from") LocalDateTime from, @Param("to") LocalDateTime to);

	@Insert("""
			INSERT INTO weekly_report (week_start, pdf_path, case_count, overview, ai_used)
			VALUES (#{weekStart}, #{pdfPath}, #{caseCount}, #{overview}, #{aiUsed})
			ON DUPLICATE KEY UPDATE pdf_path = VALUES(pdf_path), case_count = VALUES(case_count), overview = VALUES(overview),
			  ai_used = VALUES(ai_used), created_at = NOW()""")
	int upsert(WeeklyReport report);

	@Select("SELECT * FROM weekly_report ORDER BY week_start DESC")
	List<WeeklyReport> findAll();

	@Select("SELECT * FROM weekly_report WHERE report_id = #{id}")
	WeeklyReport findById(long id);
}
