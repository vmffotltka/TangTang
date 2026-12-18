package com.ssafy.court.agent;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;

import org.junit.jupiter.api.Test;

import com.ssafy.court.domain.ConsultMessage;

/** 상담 프롬프트에 서버가 덧붙이는 안내 - 바람 문장 짚기, 상대의 말(선택)을 이미 물었는지 */
class ConsultAgentHintTest {

	@Test
	void pointsOutTheWishInAMixedMessage() {
		String hint = ConsultAgent.wantHint("저랑 동생 관계인데 졸업식 때 동생이 게임하느라 안 왔어요. 강력한 처벌을 원합니다.");
		assertThat(hint).contains("\"강력한 처벌을 원합니다.\"").contains("WANT");
		assertThat(ConsultAgent.wantHint("다음부터는 말하고 갔으면 좋겠어요")).contains("WANT");
		assertThat(ConsultAgent.wantHint("어제 룸메가 우산을 빌려 갔어요")).isEmpty();
	}

	@Test
	void quoteIsAskedOnlyOnce() {
		var asked = List.of(ConsultMessage.of(1L, null, "P", "AI", "상대방인 동생이 그때 뭐라고 했는지 기억나시나요?"));
		assertThat(ConsultAgent.quoteStatus(false, List.of())).isEqualTo("아직 묻지 않음");
		assertThat(ConsultAgent.quoteStatus(false, asked)).contains("다시 묻지 마세요");
		assertThat(ConsultAgent.quoteStatus(true, asked)).isEqualTo("저장됨");
	}
}
