package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Select;

import com.ssafy.court.domain.Argument;

@Mapper
public interface ArgumentDao {

	@Insert("""
			INSERT INTO argument (case_id, side, round, content, summary, grounds, instruction)
			VALUES (#{caseId}, #{side}, #{round}, #{content}, #{summary}, #{groundsJson}, #{instruction})
			ON DUPLICATE KEY UPDATE content = VALUES(content), summary = VALUES(summary), grounds = VALUES(grounds)""")
	@Options(useGeneratedKeys = true, keyProperty = "argumentId")
	int upsert(Argument argument);

	@Select("SELECT a.*, a.grounds AS grounds_json FROM argument a WHERE case_id = #{caseId} ORDER BY round, side DESC")
	List<Argument> findByCase(long caseId);
}
