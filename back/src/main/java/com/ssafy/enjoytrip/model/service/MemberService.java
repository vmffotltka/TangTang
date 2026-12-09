package com.ssafy.enjoytrip.model.service;

import java.util.List;
import java.util.Map;

import com.ssafy.enjoytrip.model.dto.MemberDto;

public interface MemberService {

	List<String> EMAIL_DOMAINS = List.of("naver.com", "gmail.com", "daum.net", "kakao.com");

	boolean isDuplicated(String memberId);

	/** 회원가입 - 입력칸별 오류 { 입력칸 이름: 메시지 }, 비어 있으면 가입 완료 */
	Map<String, String> join(MemberDto member, String passwordConfirm);

	/** 아이디·비밀번호가 맞으면 회원(비밀번호 제외), 아니면 null */
	MemberDto login(String memberId, String password);

	/** 아이디 + 이메일이 맞으면 임시 비밀번호로 바꾸고 반환, 아니면 null */
	String resetPassword(String memberId, String email);

	MemberDto getMember(String memberId);

	/** 회원정보 수정 - 새 비밀번호는 입력했을 때만 변경. 입력칸별 오류, 비어 있으면 수정 완료 */
	Map<String, String> modify(MemberDto member, String passwordConfirm);

	void withdraw(String memberId);
}
