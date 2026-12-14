package com.ssafy.court.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.JwtProvider;
import com.ssafy.court.auth.LoginGuard;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.MemberDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.dao.VoteDao;
import com.ssafy.court.domain.Member;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.TrialCase;

/** 사건 수정 · 취하 (F1303, F1304) 와 회원 탈퇴 (F1308) 정책 - DB 없이 DAO 를 mock 으로 둡니다. */
class CaseAndMemberPolicyTest {

	private static final AuthMember PLAINTIFF = new AuthMember(1, "원고", "USER");
	private static final AuthMember OTHER = new AuthMember(2, "남", "USER");
	private static final AuthMember ADMIN = new AuthMember(9, "관리자", "ADMIN");

	private CaseDao caseDao;
	private StatementDao statementDao;
	private TrialRecordService recordService;
	private CaseService caseService;
	private CaseLifecycleService lifecycle;

	@BeforeEach
	void setUp() {
		caseDao = mock(CaseDao.class);
		statementDao = mock(StatementDao.class);
		recordService = mock(TrialRecordService.class);
		lifecycle = new CaseLifecycleService(caseDao, recordService);
		caseService = new CaseService(caseDao, statementDao, mock(VoteDao.class), mock(VerdictDao.class), recordService);
	}

	private TrialCase givenCase(String status) {
		TrialCase c = new TrialCase();
		c.setCaseId(10L);
		c.setPlaintiffId(1L);
		c.setStatus(status);
		when(recordService.requireCase(10L)).thenReturn(c);
		when(recordService.lockPreparingCase(10L)).thenReturn(c);
		when(caseDao.lockById(10L)).thenReturn(c);
		when(caseDao.deleteUnjoined(10L, 1L)).thenReturn(1);
		when(caseDao.updateInfo(eq(10L), anyString(), anyString(), anyString(), org.mockito.ArgumentMatchers.any())).thenReturn(1);
		return c;
	}

	@Test
	void 원고는_참여자가_없는_사건을_논리_삭제한다() {
		givenCase("CONSULTING");
		lifecycle.delete(10L, PLAINTIFF);
		verify(caseDao).deleteUnjoined(10L, 1L);
	}

	@Test
	void 관리자라도_당사자가_아니면_임의_삭제할_수_없다() {
		givenCase("FILED");
		assertEquals(403, assertThrows(ApiException.class, () -> lifecycle.delete(10L, ADMIN)).getStatus());
	}

	@Test
	void 원고가_아니면_취하할_수_없다() {
		givenCase("FILED");
		ApiException e = assertThrows(ApiException.class, () -> lifecycle.delete(10L, OTHER));
		assertEquals(403, e.getStatus());
		verify(caseDao, never()).deleteUnjoined(anyLong(), anyLong());
	}

	@Test
	void 종료된_사건은_삭제할_수_없다() {
		givenCase("CLOSED");
		ApiException e = assertThrows(ApiException.class, () -> lifecycle.delete(10L, PLAINTIFF));
		assertEquals(409, e.getStatus());
		verify(caseDao, never()).deleteUnjoined(anyLong(), anyLong());
	}

	@Test
	void 진술서가_확정되면_사건_내용을_고칠_수_없다() {
		givenCase("CONSULTING");
		Statement s = new Statement();
		s.setSide("P");
		s.setConfirmed(true);
		when(statementDao.findByCase(10L)).thenReturn(List.of(s));
		ApiException e = assertThrows(ApiException.class, () -> caseService.update(10L, PLAINTIFF, "제목", "생활", "요약", null));
		assertEquals(409, e.getStatus());
	}

	@Test
	void 확정_전에는_수정되고_빈_선택_항목은_null로_저장된다() {
		givenCase("FILED");
		when(statementDao.findByCase(10L)).thenReturn(List.of());
		caseService.update(10L, PLAINTIFF, " 새 제목 ", "돈", " 새 요약 ", "  ");
		verify(caseDao).updateInfo(10L, "새 제목", "돈", "새 요약", null);
	}

	@Test
	void 없는_분야로는_수정할_수_없다() {
		givenCase("FILED");
		ApiException e = assertThrows(ApiException.class, () -> caseService.update(10L, PLAINTIFF, "제목", "우주", "요약", null));
		assertEquals(400, e.getStatus());
	}

	// ------------------------------------------------------------ 회원 탈퇴 (F1308)

	private MemberService memberServiceWith(MemberDao memberDao, CaseDao cases) {
		return new MemberService(memberDao, cases, mock(VoteDao.class), mock(JwtProvider.class), new LoginGuard());
	}

	private Member activeMember(String rawPassword) {
		Member m = new Member();
		m.setMemberId(1L);
		m.setStatus("ACTIVE");
		m.setNickname("원고");
		m.setPassword(new BCryptPasswordEncoder().encode(rawPassword));
		return m;
	}

	@Test
	void 비밀번호를_5번_틀리면_맞는_비밀번호도_잠시_막는다() {
		MemberDao memberDao = mock(MemberDao.class);
		when(memberDao.findByEmail("a@b.c")).thenReturn(activeMember("pass1234"));
		MemberService members = memberServiceWith(memberDao, caseDao);
		for (int i = 0; i < 5; i++) {
			assertEquals(401, assertThrows(ApiException.class, () -> members.login("a@b.c", "wrong")).getStatus());
		}
		assertEquals(429, assertThrows(ApiException.class, () -> members.login(" A@B.C ", "pass1234")).getStatus());
		assertEquals(401, assertThrows(ApiException.class, () -> members.login("other@b.c", "wrong")).getStatus());
	}

	@Test
	void 임시_비밀번호는_일반_회원에게만_발급하고_잠금을_푼다() {
		MemberDao memberDao = mock(MemberDao.class);
		Member m = activeMember("pass1234");
		m.setRole("USER");
		when(memberDao.findByEmail("a@b.c")).thenReturn(m);
		when(memberDao.updatePassword(anyLong(), anyString())).thenAnswer(i -> {
			m.setPassword(i.getArgument(1));
			return 1;
		});
		MemberService members = memberServiceWith(memberDao, caseDao);
		for (int i = 0; i < 5; i++) assertThrows(ApiException.class, () -> members.login("a@b.c", "wrong"));
		String temp = members.issueTemporaryPassword("a@b.c");
		assertEquals(12, temp.length());
		org.junit.jupiter.api.Assertions.assertTrue(new BCryptPasswordEncoder().matches(temp, m.getPassword()));
		m.setRole("ADMIN");
		assertEquals(403, assertThrows(ApiException.class, () -> members.issueTemporaryPassword("a@b.c")).getStatus());
		assertEquals(404, assertThrows(ApiException.class, () -> members.issueTemporaryPassword("no@b.c")).getStatus());
		// 잠금이 풀려 다시 5번까지는 401
		assertEquals(401, assertThrows(ApiException.class, () -> members.login("a@b.c", "wrong")).getStatus());
	}

	@Test
	void 선고_전_사건이_있으면_탈퇴할_수_없다() {
		MemberDao memberDao = mock(MemberDao.class);
		when(memberDao.findById(1L)).thenReturn(activeMember("pass1234"));
		when(caseDao.countOpenAsParty(1L)).thenReturn(2);
		ApiException e = assertThrows(ApiException.class, () -> memberServiceWith(memberDao, caseDao).withdraw(1L, "pass1234"));
		assertEquals(409, e.getStatus());
		verify(memberDao, never()).withdraw(anyLong(), anyString());
	}

	@Test
	void 탈퇴는_행을_지우지_않고_비활성화한다() {
		MemberDao memberDao = mock(MemberDao.class);
		when(memberDao.findById(1L)).thenReturn(activeMember("pass1234"));
		when(caseDao.countOpenAsParty(1L)).thenReturn(0);
		memberServiceWith(memberDao, caseDao).withdraw(1L, "pass1234");
		verify(memberDao).withdraw(eq(1L), anyString());
	}

	@Test
	void 비밀번호가_틀리면_탈퇴되지_않는다() {
		MemberDao memberDao = mock(MemberDao.class);
		when(memberDao.findById(1L)).thenReturn(activeMember("pass1234"));
		assertThrows(ApiException.class, () -> memberServiceWith(memberDao, caseDao).withdraw(1L, "wrong"));
		verify(memberDao, never()).withdraw(anyLong(), anyString());
	}

	@Test
	void 탈퇴한_회원은_로그인할_수_없다() {
		MemberDao memberDao = mock(MemberDao.class);
		Member m = activeMember("pass1234");
		m.setStatus("WITHDRAWN");
		when(memberDao.findByEmail("a@b.c")).thenReturn(m);
		ApiException e = assertThrows(ApiException.class, () -> memberServiceWith(memberDao, caseDao).login("a@b.c", "pass1234"));
		assertEquals(401, e.getStatus());
	}

	@Test
	void 탈퇴회원_으로_시작하는_닉네임은_쓸_수_없다() {
		MemberDao memberDao = mock(MemberDao.class);
		assertThrows(ApiException.class, () -> memberServiceWith(memberDao, caseDao).signup("a@b.c", "pass1234", "탈퇴회원3", null));
		verify(memberDao, never()).insert(org.mockito.ArgumentMatchers.any());
	}
}
