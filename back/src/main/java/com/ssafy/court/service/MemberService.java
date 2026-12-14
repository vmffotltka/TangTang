package com.ssafy.court.service;

import java.security.SecureRandom;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.auth.JwtProvider;
import com.ssafy.court.auth.LoginGuard;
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
	private static final String PASSWORD_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789";

	private final MemberDao memberDao;
	private final CaseDao caseDao;
	private final VoteDao voteDao;
	private final JwtProvider jwtProvider;
	private final LoginGuard loginGuard;

	@Transactional
	public Member signup(String email, String password, String nickname, String bio) {
		if (memberDao.findByEmail(email.strip()) != null) throw ApiException.conflict("이미 가입된 이메일입니다.");
		checkNickname(nickname);
		Member m = new Member();
		m.setEmail(email.strip());
		m.setPassword(ENCODER.encode(password));
		m.setNickname(nickname.strip());
		m.setBio(bio == null || bio.isBlank() ? null : bio.strip());
		memberDao.insert(m);
		return memberDao.findById(m.getMemberId());
	}

	public Map<String, Object> login(String email, String password) {
		loginGuard.requireUnlocked(email);
		Member m = memberDao.findByEmail(email.strip());
		if (m == null || !m.isActive() || !ENCODER.matches(password, m.getPassword())) {
			loginGuard.failed(email);
			throw new ApiException(401, "이메일 또는 비밀번호가 올바르지 않습니다.");
		}
		loginGuard.succeeded(email);
		return Map.of("accessToken", jwtProvider.issue(m.getMemberId(), m.getNickname(), m.getRole()), "member", m);
	}

	/** "탈퇴회원N" 은 탈퇴 처리에 쓰는 이름이라 가입 · 수정에서 막습니다. */
	private static void checkNickname(String nickname) {
		if (nickname.strip().startsWith("탈퇴회원")) throw ApiException.badRequest("쓸 수 없는 닉네임입니다.");
	}

	/**
	 * 비밀번호 찾기 - 관리자가 본인을 확인한 뒤 임시 비밀번호를 발급합니다 (관리자 API 에서만 부릅니다).
	 * 닉네임은 랭킹 · 게시글에 공개돼 있어 이메일 + 닉네임으로는 본인 확인이 되지 않습니다.
	 */
	@Transactional
	public String issueTemporaryPassword(String email) {
		Member m = memberDao.findByEmail(email.strip());
		if (m == null || !m.isActive()) throw ApiException.notFound("일치하는 회원");
		if ("ADMIN".equals(m.getRole())) throw ApiException.forbidden("관리자 계정의 비밀번호는 발급할 수 없습니다.");
		StringBuilder temp = new StringBuilder();
		for (int i = 0; i < 12; i++) temp.append(PASSWORD_CHARS.charAt(RANDOM.nextInt(PASSWORD_CHARS.length())));
		memberDao.updatePassword(m.getMemberId(), ENCODER.encode(temp));
		loginGuard.succeeded(email);
		return temp.toString();
	}

	public Member get(long memberId) {
		Member m = memberDao.findById(memberId);
		if (m == null || !m.isActive()) throw ApiException.notFound("회원");
		return m;
	}

	@Transactional
	public Member update(long memberId, String nickname, String bio, String currentPassword, String newPassword) {
		Member m = get(memberId);
		if (nickname != null && !nickname.isBlank() && !nickname.equals(m.getNickname())) checkNickname(nickname);
		if (nickname != null && !nickname.isBlank() && !nickname.equals(m.getNickname())) memberDao.updateNickname(memberId, nickname.strip());
		// 수정 가능: 닉네임 · 한 줄 소개 · 비밀번호 / 수정 불가: 이메일(로그인 아이디) · 가입일 · 논리력 점수
		if (bio != null && !bio.strip().equals(m.getBio() == null ? "" : m.getBio())) memberDao.updateBio(memberId, bio.isBlank() ? null : bio.strip());
		if (newPassword != null && !newPassword.isBlank()) {
			if (currentPassword == null || !ENCODER.matches(currentPassword, m.getPassword())) throw ApiException.badRequest("현재 비밀번호가 올바르지 않습니다.");
			if (newPassword.length() < 8) throw ApiException.badRequest("비밀번호는 8자 이상이어야 합니다.");
			memberDao.updatePassword(memberId, ENCODER.encode(newPassword));
		}
		return get(memberId);
	}

	/**
	 * 회원 탈퇴 (F1308) - 정책
	 * 1. 비밀번호를 다시 확인합니다.
	 * 2. 당사자로 걸린 사건이 선고 전이면 탈퇴할 수 없습니다 (변론 전이면 사건을 먼저 취하, 변론 중이면 선고 후 탈퇴).
	 *    상대방의 재판이 중간에 끊기지 않게 하기 위해서입니다.
	 * 3. 회원 행은 지우지 않고 WITHDRAWN 으로 바꾸며 이메일 · 닉네임을 익명 값으로 덮습니다.
	 *    선고된 사건, 배심원 투표, 글 · 댓글은 "탈퇴회원N" 이름으로 남아 판결 · 랭킹 통계가 바뀌지 않습니다.
	 * 4. 이후 로그인 · 기존 토큰 사용이 모두 막힙니다 (LoginArgumentResolver 가 회원 상태를 확인).
	 */
	@Transactional
	public void withdraw(long memberId, String password) {
		Member m = get(memberId);
		if (password == null || !ENCODER.matches(password, m.getPassword())) throw ApiException.badRequest("비밀번호가 올바르지 않습니다.");
		int open = caseDao.countOpenAsParty(memberId);
		if (open > 0) {
			throw ApiException.conflict("진행 중인 사건이 " + open + "건 있습니다. 상대방 참여 전에는 삭제하고, 참여 후에는 합의 종료하거나 선고 뒤에 탈퇴해 주세요. 상담도 먼저 종료해 주세요.");
		}
		byte[] random = new byte[24];
		RANDOM.nextBytes(random);
		memberDao.withdraw(memberId, ENCODER.encode(java.util.HexFormat.of().formatHex(random)));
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
