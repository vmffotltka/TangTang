package com.ssafy.court.auth;

import org.springframework.core.MethodParameter;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.support.WebDataBinderFactory;
import org.springframework.web.context.request.NativeWebRequest;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.method.support.ModelAndViewContainer;

import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.MemberDao;

import lombok.RequiredArgsConstructor;

/** @Login AuthMember 파라미터 처리 - 권한은 액터 단위(비회원, 회원, 사건 당사자, 관리자)로 나눕니다. */
@Component
@RequiredArgsConstructor
public class LoginArgumentResolver implements HandlerMethodArgumentResolver {

	private final JwtProvider jwtProvider;
	private final MemberDao memberDao;

	@Override
	public boolean supportsParameter(MethodParameter parameter) {
		return parameter.hasParameterAnnotation(Login.class) && parameter.getParameterType() == AuthMember.class;
	}

	@Override
	public Object resolveArgument(MethodParameter parameter, ModelAndViewContainer mav, NativeWebRequest request,
			WebDataBinderFactory binderFactory) {
		Login login = parameter.getParameterAnnotation(Login.class);
		String token = bearer(request.getHeader("Authorization"));
		AuthMember member = token == null ? null : jwtProvider.parse(token);
		// 탈퇴한 회원의 토큰은 만료 전이어도 쓸 수 없습니다 (F1308).
		if (member != null && !memberDao.isActive(member.memberId())) member = null;
		if (member == null && login.required()) throw ApiException.unauthorized();
		if (member != null && login.admin() && !member.isAdmin()) throw ApiException.forbidden("관리자만 사용할 수 있습니다.");
		return member;
	}

	public static String bearer(String header) {
		if (header == null || !header.startsWith("Bearer ")) return null;
		String token = header.substring(7).strip();
		return token.isEmpty() ? null : token;
	}
}
