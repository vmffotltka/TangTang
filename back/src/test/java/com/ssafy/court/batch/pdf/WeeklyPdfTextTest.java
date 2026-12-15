package com.ssafy.court.batch.pdf;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

/** 탕탕 미션의 이모지는 화면에서는 그대로, 이모지 글꼴이 없는 주간 판례집 PDF 에서만 뺍니다. */
class WeeklyPdfTextTest {

	@Test
	void emojiIsRemovedOnlyForThePdf() {
		assertThat(WeeklyReportPdfRenderer.noEmoji("☔ 피고는 우산에 포스트잇 붙여서 반납하기! 👑")).isEqualTo("피고는 우산에 포스트잇 붙여서 반납하기!");
		assertThat(WeeklyReportPdfRenderer.noEmoji("🤝 둘이 같이 ❤️ 커피")).isEqualTo("둘이 같이 커피");
		assertThat(WeeklyReportPdfRenderer.noEmoji("커피 한 잔")).isEqualTo("커피 한 잔");
		assertThat(WeeklyReportPdfRenderer.noEmoji(null)).isNull();
	}
}
