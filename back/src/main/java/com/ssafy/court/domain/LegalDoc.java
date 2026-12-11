package com.ssafy.court.domain;

import java.time.LocalDateTime;

import com.fasterxml.jackson.annotation.JsonIgnore;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/** 법령 근거 자료 한 덩어리 (조문, 긴 조문은 항 · 호) - 법령 근거 검색(RAG)의 검색 단위 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class LegalDoc {
	private Long docId;
	private String sourceKey;
	private String lawName;
	private String ref;
	private String title;
	private String content;
	private String url;
	private String effectiveDate;
	/** AI 가 쓴 "이 조문이 문제 되는 일상 상황" - 일상어 질의와 법령 용어 사이를 잇는 검색 확장용 (법령 본문 아님) */
	private String gloss;
	@JsonIgnore
	private byte[] embedding;
	private String embeddingModel;
	private LocalDateTime collectedAt;
}
