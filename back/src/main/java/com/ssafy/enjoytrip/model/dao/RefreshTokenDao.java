package com.ssafy.enjoytrip.model.dao;

import java.time.LocalDateTime;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

/** refresh_token - SQL 은 resources/mappers/refresh-token.xml */
@Mapper
public interface RefreshTokenDao {

	int insert(@Param("tokenHash") String tokenHash, @Param("memberId") String memberId,
			@Param("expiresAt") LocalDateTime expiresAt);

	/** 만료되지 않은 토큰의 회원 아이디, 없으면 null */
	String findMemberId(String tokenHash);

	int delete(String tokenHash);

	/** 회원의 만료된 토큰 정리 */
	int deleteExpired(String memberId);
}
