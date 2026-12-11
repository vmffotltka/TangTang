package com.ssafy.court.domain;

import java.time.LocalDateTime;

import com.fasterxml.jackson.annotation.JsonIgnore;

import lombok.Data;

@Data
public class Member {
	private Long memberId;
	private String email;
	@JsonIgnore
	private String password;
	private String nickname;
	private String bio;
	private String role;
	private String accountType;
	public boolean isGuest() { return "GUEST".equals(accountType); }
	private int elo;
	private String status;
	private LocalDateTime createdAt;

	@JsonIgnore
	public boolean isActive() {
		return status == null || "ACTIVE".equals(status);
	}
}
