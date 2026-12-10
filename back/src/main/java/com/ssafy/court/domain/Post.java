package com.ssafy.court.domain;

import java.time.LocalDateTime;

import lombok.Data;

/** 공지사항 · 자유게시판 공용 글 */
@Data
public class Post {
	private Long id;
	private Long memberId;
	private String nickname;
	private String title;
	private String content;
	private boolean pinned;
	private int viewCount;
	private int commentCount;
	private boolean blinded;
	private LocalDateTime createdAt;
	private LocalDateTime updatedAt;
}
