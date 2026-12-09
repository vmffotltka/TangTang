package com.ssafy.enjoytrip.model.dao;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.model.dto.MemberDto;

/** members - SQL 은 resources/mappers/member.xml */
@Mapper
public interface MemberDao {

	int idCheck(String memberId);

	int joinMember(MemberDto member);

	/** 회원 조회 (비밀번호 해시, 시도/구군 이름 포함) */
	MemberDto getMember(String memberId);

	/** 이름, 이메일, 지역 수정 (memberPassword 가 있으면 비밀번호도) */
	int updateMember(MemberDto member);

	int updatePassword(@Param("memberId") String memberId, @Param("passwordHash") String passwordHash);

	int deleteMember(String memberId);
}
