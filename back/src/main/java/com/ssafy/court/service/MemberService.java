package com.ssafy.court.service;

import java.security.SecureRandom;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.auth.JwtProvider;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.MemberDao;
import com.ssafy.court.dao.VoteDao;
import com.ssafy.court.domain.Member;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;

/** 회원 관리 (F01), 로그인 (F02), 마이페이지 (F03) */
@Service
@RequiredArgsConstructor
public class MemberService {

	private static final BCryptPasswordEncoder ENCODER = new BCryptPasswordEncoder();
	private static final SecureRandom RANDOM = new SecureRandom();

	private final MemberDao memberDao;
	private final CaseDao caseDao;
	private final VoteDao voteDao;
	private final JwtProvider jwtProvider;

	@Transactional
	public Member signup(String email, String password, String nickname) {
		if (memberDao.findByEmail(email.strip()) != null) throw ApiException.conflict("이미 가입된 이메일입니다.");
		Member m = new Member();
		m.setEmail(email.strip());
		m.setPassword(ENCODER.encode(password));
		m.setNickname(nickname.strip());
		memberDao.insert(m);
		return memberDao.findById(m.getMemberId());
	}

	public Map<String, Object> login(String email, String password) {
		Member m = memberDao.findByEmail(email.strip());
		if (m == null || !ENCODER.matches(password, m.getPassword())) {
			throw new ApiException(401, "이메일 또는 비밀번호가 올바르지 않습니다.");
		}
		return Map.of("accessToken", jwtProvider.issue(m.getMemberId(), m.getNickname(), m.getRole()), "member", m);
	}

	/** 비밀번호 찾기 - 메일 서버 없이 이메일 + 닉네임이 맞으면 임시 비밀번호를 발급합니다. */
	@Transactional
	public String resetPassword(String email, String nickname) {
		Member m = memberDao.findByEmail(email.strip());
		if (m == null || !m.getNickname().equals(nickname.strip())) throw ApiException.notFound("일치하는 회원");
		String temp = "tmp" + Integer.toString(100000 + RANDOM.nextInt(900000)) + "!";
		memberDao.updatePassword(m.getMemberId(), ENCODER.encode(temp));
		return temp;
	}

	public Member get(long memberId) {
		Member m = memberDao.findById(memberId);
		if (m == null) throw ApiException.notFound("회원");
		return m;
	}

	@Transactional
	public Member update(long memberId, String nickname, String currentPassword, String newPassword) {
		Member m = get(memberId);
		if (nickname != null && !nickname.isBlank() && !nickname.equals(m.getNickname())) memberDao.updateNickname(memberId, nickname.strip());
		if (newPassword != null && !newPassword.isBlank()) {
			if (currentPassword == null || !ENCODER.matches(currentPassword, m.getPassword())) throw ApiException.badRequest("현재 비밀번호가 올바르지 않습니다.");
			if (newPassword.length() < 8) throw ApiException.badRequest("비밀번호는 8자 이상이어야 합니다.");
			memberDao.updatePassword(memberId, ENCODER.encode(newPassword));
		}
		return get(memberId);
	}

	@Transactional
	public void withdraw(long memberId, String password) {
		Member m = get(memberId);
		if (password == null || !ENCODER.matches(password, m.getPassword())) throw ApiException.badRequest("비밀번호가 올바르지 않습니다.");
		memberDao.delete(memberId);
	}

	/** 마이페이지 - 내 사건, 전적(승/패/화해), 배심원 논리력 점수와 변동 */
	public Map<String, Object> myPage(long memberId) {
		Member m = get(memberId);
		List<TrialCase> cases = caseDao.search(null, null, null, null, memberId, "latest", 50, 0);
		int win = 0, lose = 0, settle = 0;
		for (TrialCase c : cases) {
			if (c.getRuling() == null) continue;
			String mySide = c.sideOf(memberId);
			if ("SETTLE".equals(c.getRuling())) settle++;
			else if (c.getRuling().equals(mySide)) win++;
			else lose++;
		}
		Map<String, Object> jury = voteDao.juryRecord(memberId);
		Map<String, Object> page = new LinkedHashMap<>();
		page.put("member", m);
		page.put("cases", cases);
		page.put("record", Map.of("win", win, "lose", lose, "settle", settle));
		page.put("jury", jury);
		page.put("eloHistory", memberDao.eloHistory(memberId));
		return page;
	}
}
