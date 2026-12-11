package com.ssafy.court.agent;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;

/** 판결문의 "근거 법령" = 이유에 실제로 쓴 인용 ∩ Planner 가 검색한 조문 */
class JudgeCitedLawsTest {

	private static final List<Map<String, Object>> RETRIEVED = List.of(
			Map.of("ref", "민법 제759조", "title", "동물의 점유자의 책임", "content", "동물의 점유자는 그 동물이 타인에게 가한 손해를 배상할 책임이 있다.", "url", "u1"),
			Map.of("ref", "경범죄 처벌법 제3조 제1항 제21호", "title", "경범죄의 종류", "content", "인근소란 등", "url", "u2"),
			Map.of("ref", "민법 제609조", "title", "사용대차의 의의", "content", "사용대차는", "url", "u3"));
	private static final List<String> NAMES = List.of("민법", "경범죄 처벌법");

	@Test
	void onlyLawsUsedInReasoningAndRetrievedAreShown() {
		List<Map<String, Object>> laws = JudgeAgent.citedLaws("민법 제759조의 취지에 비추어 보면 손해를 물어야 한다. 민법 제750조도 같다.", RETRIEVED, NAMES);
		assertThat(laws).extracting(l -> l.get("ref")).containsExactly("민법 제759조");
		assertThat(laws.get(0)).containsEntry("url", "u1").containsKey("excerpt");
	}

	@Test
	void articleLevelCitationMatchesRetrievedItemChunk() {
		List<Map<String, Object>> laws = JudgeAgent.citedLaws("경범죄 처벌법 제3조의 취지(인근소란)에 비추어", RETRIEVED, NAMES);
		assertThat(laws).extracting(l -> l.get("ref")).containsExactly("경범죄 처벌법 제3조 제1항 제21호");
	}

	@Test
	void retrievedButUnusedLawIsNotShown() {
		// 약속 다툼 - 검색은 됐지만 이유에 쓰지 않은 민법 제609조는 근거 법령에 나오지 않음
		assertThat(JudgeAgent.citedLaws("피고는 약속한 설거지 당번을 지키지 않았다. (원고의 [사실1])", RETRIEVED, NAMES)).isEmpty();
	}
}
