package com.ssafy.enjoytrip.model.dto;

import lombok.Data;

/**
 * 회원가입 · 회원정보 수정 폼 (@ModelAttribute 로 받음)
 * 입력칸 이름(name, sido, ...)은 프론트엔드 저장소의 Vue 화면(src/components/member/MemberFields.vue)과 같습니다.
 */
@Data
public class MemberForm {

	private String id;
	private String name;
	private String password;
	private String passwordConfirm;
	private String emailId;
	private String emailDomain;
	private String sido;
	private String gugun;

	/** 비밀번호를 뺀 값은 앞뒤 공백을 지워서 MemberDto 로 */
	public MemberDto toMember() {
		return MemberDto.builder()
				.memberId(trim(id))
				.memberName(trim(name))
				.memberPassword(password)
				.emailId(trim(emailId))
				.emailDomain(trim(emailDomain))
				.sidoCode(trim(sido))
				.gugunCode(trim(gugun))
				.build();
	}

	private static String trim(String value) {
		return value == null ? "" : value.trim();
	}
}
