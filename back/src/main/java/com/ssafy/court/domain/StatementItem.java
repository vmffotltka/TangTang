package com.ssafy.court.domain;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class StatementItem {
	private Long itemId;
	private Long statementId;
	private String itemType;
	private String slot;
	private String content;
	private int orderNo;

	public static StatementItem of(String itemType, String slot, String content) {
		return new StatementItem(null, null, itemType, slot, content, 0);
	}
}
