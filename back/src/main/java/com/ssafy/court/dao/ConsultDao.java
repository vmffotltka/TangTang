package com.ssafy.court.dao;

import java.util.List;

import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import com.ssafy.court.domain.ConsultMessage;

@Mapper
public interface ConsultDao {

	@Insert("INSERT INTO consult_message (case_id, member_id, side, role, content) VALUES (#{caseId}, #{memberId}, #{side}, #{role}, #{content})")
	@Options(useGeneratedKeys = true, keyProperty = "messageId")
	int insert(ConsultMessage message);

	@Select("SELECT * FROM consult_message WHERE case_id = #{caseId} AND side = #{side} ORDER BY created_at, message_id")
	List<ConsultMessage> findBySide(@Param("caseId") long caseId, @Param("side") String side);
}
