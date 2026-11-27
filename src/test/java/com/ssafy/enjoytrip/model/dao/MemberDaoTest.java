package com.ssafy.enjoytrip.model.dao;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.RegionDto;

/**
 * MemberDao · RegionDao (MyBatis 매퍼) 테스트 - db/enjoytrip.sql 로 만든 DB(더미 데이터 포함)에서 실행
 * 테스트마다 트랜잭션을 시작하고 끝나면 롤백하므로 데이터는 바뀌지 않습니다.
 */
@SpringBootTest
@Transactional
class MemberDaoTest {

	@Autowired
	MemberDao memberDao;

	@Autowired
	RegionDao regionDao;

	private static MemberDto newMember(String id) {
		return MemberDto.builder().memberId(id).memberName("테스트").memberPassword("hash")
				.emailId(id).emailDomain("naver.com").sidoCode("11").gugunCode("").build();
	}

	@Test
	@DisplayName("getMember: 시도·구군 이름과 가입일까지 DTO 필드로 매핑 (underscore → camelCase)")
	void getMember() {
		MemberDto member = memberDao.getMember("ssafy");
		assertEquals("김싸피", member.getMemberName());
		assertEquals("ssafy@naver.com", member.getEmail());
		assertEquals("11", member.getSidoCode());
		assertNotNull(member.getSidoName());
		assertNotNull(member.getGugunName());
		assertNotNull(member.getJoinDate());
		assertTrue(member.getMemberPassword().startsWith("pbkdf2$"));

		assertNull(memberDao.getMember("notexist"));
	}

	@Test
	@DisplayName("joinMember: 구군을 선택하지 않으면('') NULL 로 저장, role 은 user")
	void joinMember() {
		assertEquals(1, memberDao.joinMember(newMember("daotest01")));
		assertEquals(1, memberDao.idCheck("daotest01"));

		MemberDto saved = memberDao.getMember("daotest01");
		assertNull(saved.getGugunCode());
		assertEquals("user", saved.getRole());
	}

	@Test
	@DisplayName("updateMember: 비밀번호가 null 이면 비밀번호는 그대로 (동적 SQL <if>)")
	void updateMember() {
		String before = memberDao.getMember("ssafy").getMemberPassword();

		MemberDto change = memberDao.getMember("ssafy").toBuilder().memberName("이름변경").memberPassword(null).build();
		assertEquals(1, memberDao.updateMember(change));
		MemberDto after = memberDao.getMember("ssafy");
		assertEquals("이름변경", after.getMemberName());
		assertEquals(before, after.getMemberPassword());

		assertEquals(1, memberDao.updatePassword("ssafy", "newhash"));
		assertEquals("newhash", memberDao.getMember("ssafy").getMemberPassword());
	}

	@Test
	void deleteMember() {
		memberDao.joinMember(newMember("daotest02"));
		assertEquals(1, memberDao.deleteMember("daotest02"));
		assertEquals(0, memberDao.deleteMember("daotest02"));
	}

	@Test
	@DisplayName("RegionDao: 시도 목록 · 존재 확인 · 지역 키")
	void region() {
		List<RegionDto> sidos = regionDao.listSido();
		assertFalse(sidos.isEmpty());
		assertNotNull(sidos.get(0).getCode());
		assertNotNull(sidos.get(0).getName());

		assertTrue(regionDao.existsSido("11"));
		assertFalse(regionDao.existsSido("99"));
		assertTrue(regionDao.existsGugun("11", "680"));
		assertTrue(regionDao.listRegionKeys().contains("11.680"));
	}
}
