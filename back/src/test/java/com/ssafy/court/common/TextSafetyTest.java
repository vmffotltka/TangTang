package com.ssafy.court.common;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

/** 실명 + 호칭 가리기 - 호칭처럼 보이는 동사("과장해서")는 그대로 둡니다. */
class TextSafetyTest {

	@Test
	void masksNamesWithTitles() {
		assertThat(TextSafety.mask("김민지 씨가 그랬어요")).isEqualTo("김OO 씨가 그랬어요");
		assertThat(TextSafety.mask("박준호님이 왔다")).isEqualTo("박OO님이 왔다");
		assertThat(TextSafety.mask("이수진 과장한테 말했다")).isEqualTo("이OO 과장한테 말했다");
		assertThat(TextSafety.mask("정하늘 대리.")).isEqualTo("정OO 대리.");
	}

	@Test
	void leavesVerbsThatLookLikeTitles() {
		// 비교 시험에서 "얘기를 하면서 과장해서" 가 "하OO 과장해서" 로 가려졌습니다
		assertThat(TextSafety.mask("약속을 어긴 얘기를 하면서 과장해서 말했어요")).isEqualTo("약속을 어긴 얘기를 하면서 과장해서 말했어요");
	}
}
