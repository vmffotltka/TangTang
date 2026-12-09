package com.ssafy.court.dao;

import java.util.Map;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/** 항소 (F17) */
@Mapper
public interface AppealDao {

	@Insert("INSERT INTO appeal (case_id, appellant_id, reason) VALUES (#{caseId}, #{memberId}, #{reason})")
	int insert(@Param("caseId") long caseId, @Param("memberId") long memberId, @Param("reason") String reason);

	@Select("SELECT a.appeal_id AS appealId, a.reason, a.created_at AS createdAt, m.nickname FROM appeal a LEFT JOIN member m ON m.member_id = a.appellant_id WHERE a.case_id = #{caseId}")
	Map<String, Object> findByCase(long caseId);
}
