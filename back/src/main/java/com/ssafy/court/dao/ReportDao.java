package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import com.ssafy.court.domain.Report;

/** 신고와 모더레이션 (F26) */
@Mapper
public interface ReportDao {

	@Insert("INSERT INTO report (reporter_id, target_type, target_id, reason) VALUES (#{reporterId}, #{targetType}, #{targetId}, #{reason})")
	@Options(useGeneratedKeys = true, keyProperty = "reportId")
	int insert(Report report);

	@Select("""
			SELECT r.*, m.nickname AS reporter_nickname,
			  CASE r.target_type
			    WHEN 'CASE' THEN (SELECT c.title FROM trial_case c WHERE c.case_id = r.target_id)
			    WHEN 'BOARD' THEN (SELECT b.title FROM board b WHERE b.board_id = r.target_id)
			    ELSE (SELECT cm.content FROM comment cm WHERE cm.comment_id = r.target_id) END AS target_preview
			FROM report r LEFT JOIN member m ON m.member_id = r.reporter_id
			ORDER BY r.status = 'PENDING' DESC, r.report_id DESC LIMIT 100""")
	List<Report> findRecent();

	@Select("SELECT * FROM report WHERE report_id = #{id}")
	Report findById(long id);

	@Update("UPDATE report SET status = #{status}, handled_at = NOW() WHERE report_id = #{id}")
	int handle(@Param("id") long id, @Param("status") String status);
}
