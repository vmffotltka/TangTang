package com.ssafy.enjoytrip.model.service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.HexFormat;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.auth.JwtProvider;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dao.RefreshTokenDao;
import com.ssafy.enjoytrip.model.dto.MemberDto;

@Service
@Transactional
public class AuthServiceImpl implements AuthService {

	private static final SecureRandom RANDOM = new SecureRandom();

	private final MemberService memberService;
	private final RefreshTokenDao refreshTokenDao;
	private final JwtProvider jwtProvider;
	private final long refreshTokenDays;

	public AuthServiceImpl(MemberService memberService, RefreshTokenDao refreshTokenDao, JwtProvider jwtProvider,
			@Value("${jwt.refresh-token-days:14}") long refreshTokenDays) {
		this.memberService = memberService;
		this.refreshTokenDao = refreshTokenDao;
		this.jwtProvider = jwtProvider;
		this.refreshTokenDays = refreshTokenDays;
	}

	@Override
	public Tokens login(String memberId, String password) {
		MemberDto user = memberService.login(memberId, password);
		if (user == null) throw new ServiceException(401, "아이디 또는 비밀번호가 올바르지 않습니다.");
		return issue(user);
	}

	@Override
	public Tokens refresh(String refreshToken) {
		if (refreshToken == null || refreshToken.isBlank()) throw new ServiceException(401, "로그인이 필요합니다.");
		String hash = hash(refreshToken);
		String memberId = refreshTokenDao.findMemberId(hash);
		if (memberId == null) throw new ServiceException(401, "로그인이 만료되었습니다. 다시 로그인하세요.");

		MemberDto user = memberService.getMember(memberId);
		refreshTokenDao.delete(hash); // 한 번 쓴 Refresh Token 은 폐기 (탈취된 토큰 재사용 방지)
		if (user == null) throw new ServiceException(401, "회원 정보가 없습니다.");
		return issue(user);
	}

	@Override
	@Transactional(readOnly = true)
	public String reissueAccessToken(String memberId) {
		MemberDto user = memberService.getMember(memberId);
		if (user == null) throw ServiceException.notFound("회원 정보가 없습니다.");
		return jwtProvider.createAccessToken(user);
	}

	@Override
	public void logout(String refreshToken) {
		if (refreshToken != null && !refreshToken.isBlank()) refreshTokenDao.delete(hash(refreshToken));
	}

	@Override
	public long accessTokenSeconds() {
		return jwtProvider.getAccessTokenSeconds();
	}

	@Override
	public long refreshTokenSeconds() {
		return refreshTokenDays * 24 * 60 * 60;
	}

	private Tokens issue(MemberDto user) {
		byte[] bytes = new byte[32];
		RANDOM.nextBytes(bytes);
		String refreshToken = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);

		refreshTokenDao.deleteExpired(user.getMemberId());
		refreshTokenDao.insert(hash(refreshToken), user.getMemberId(), LocalDateTime.now().plusDays(refreshTokenDays));
		return new Tokens(jwtProvider.createAccessToken(user), refreshToken, user);
	}

	private static String hash(String token) {
		try {
			byte[] digest = MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.UTF_8));
			return HexFormat.of().formatHex(digest);
		} catch (NoSuchAlgorithmException e) {
			throw new IllegalStateException(e);
		}
	}
}
