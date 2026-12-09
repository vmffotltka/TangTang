package com.ssafy.court.batch.domain;

import java.time.LocalDateTime;

import lombok.Data;

/** 주간 판례집에 실리는 사건 한 건 (판결문 + 배심원 결과 + AI 판결 요지) */
@Data
public class WeeklyCase {
	private Long caseId;
	private String caseNo;
	private String title;
	private String category;
	private String summary;
	private String ruling;
	private String orderText;
	private String reason;
	private String penalty;
	private String citedPrecedents;
	private String juryResult;
	private int juryP;
	private int juryD;
	private int jurySettle;
	private Boolean isMatched;
	private int voteCount;
	private int upCount;
	private int commentCount;
	private LocalDateTime sentencedAt;
	/** AI 가 쓴 판결 요지 */
	private String gist;

	/** 화제성 = 투표 수 + 흥미로움 x 2 + 방청석 댓글 수 */
	public int heat() {
		return voteCount + upCount * 2 + commentCount;
	}
}
