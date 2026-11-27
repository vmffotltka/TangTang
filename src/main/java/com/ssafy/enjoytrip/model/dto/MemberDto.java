package com.ssafy.enjoytrip.model.dto;

import java.time.LocalDateTime;

import com.fasterxml.jackson.annotation.JsonIgnore;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;
import lombok.ToString;

/** members (+ 시도/구군 이름) */
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder(toBuilder = true)
public class MemberDto {

	private String memberId;
	private String memberName;
	@JsonIgnore
	@ToString.Exclude
	private String memberPassword;
	private String emailId;
	private String emailDomain;
	private String sidoCode;
	private String sidoName;
	private String gugunCode;
	private String gugunName;
	private String role;
	private LocalDateTime joinDate;

	public boolean isAdmin() {
		return "admin".equals(role);
	}

	public String getEmail() {
		return emailId + "@" + emailDomain;
	}

	/** JSP 표시용 가입일 (yyyy-MM-dd) */
	public String getJoinDateText() {
		return joinDate == null ? "" : joinDate.toLocalDate().toString();
	}

	/** 세션에 넣을 때는 비밀번호를 뺀 복사본을 씁니다. */
	public MemberDto withoutPassword() {
		return toBuilder().memberPassword(null).build();
	}
}
