package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.Test;

/**
 * 사실 확인관이 세 번 모두 지적해도 AI 변론을 통째로 버리지 않고, 지적 받은 문장만 뺍니다.
 * (실행 중 변론 6개가 모두 진술서를 붙여 넣은 틀 문안이 되어, 개정 때 읽은 진술과 같은 말만 되풀이했습니다.)
 * 지적 문구는 실제 축의금 사건 로그에서 가져왔습니다.
 */
class LawyerFlagTrimTest {

	@Test
	void 확인관이_의견이나_평가라고_적은_지적은_사실_오류로_세지_않는다() {
		List<String> flagged = List.of(
				"과오납된 부분은 돌려주는 것이 신뢰와 상식을 지키는 길이라는 표현에서 '신뢰와 상식'에 관한 사실적 근거 - 이는 의견 또는 평가임.",
				"원고가 1인 하루 두 개 기준을 제안한 상황에서, 지금 필요한 것은 최소한의 질서입니다 - '지금 필요한 것은 최소한의 질서'라는 부분은 사실이 아니라 의견임.",
				"원고가 통장 정리를 통해 실수를 알게 된 즉시 반환을 요구했다는 부분 - '즉시'라는 시점 단정은 기록에 없음. 원고 진술서에는 3주 뒤에 요구했다고만 되어 있음.",
				"실수가 분명히 인정되는 상황에서는 - 실수라는 점이 쌍방 진술로 '분명히 인정'된 것은 아님. 평가임. 피고가 실수임을 인정하지 않음.");
		List<String> facts = LawyerAgent.factualOnly(flagged);
		assertEquals(2, facts.size());
		assertTrue(facts.get(0).contains("즉시"));
		assertTrue(facts.get(1).contains("분명히 인정"));
	}

	@Test
	void 지적_받은_문장만_빼고_나머지_변론은_살린다() {
		String content = "원고는 5만 원을 보내려다 0을 하나 더 눌러 50만 원을 보냈습니다. 다른 동기들 결혼식에는 모두 5만 원을 냈습니다.\n\n"
				+ "원고는 실수를 알게 된 즉시 반환을 요구했습니다. 답장은 고맙다는 말에 예의상 한 인사였을 뿐 금액을 확인한 것이 아닙니다. "
				+ "민법 제741조에 따라 법률상 원인 없이 얻은 45만 원은 돌려주어야 합니다.";
		String speech = "원고는 5만 원을 보내려다 50만 원을 보냈습니다.\n실수를 알게 된 즉시 반환을 요구했습니다.\n민법 제741조에 따라 45만 원을 돌려주어야 합니다.";
		LawyerAgent.Draft d = new LawyerAgent.Draft(content, speech, true);
		LawyerAgent.Draft trimmed = LawyerAgent.withoutFlagged(d, List.of("'원고는 실수를 알게 된 즉시 반환을 요구했습니다' - '즉시'는 기록에 없음. 3주 뒤에 요구함."));
		assertNotNull(trimmed);
		assertFalse(trimmed.content().contains("즉시"));
		assertFalse(trimmed.summary().contains("즉시"));
		assertTrue(trimmed.content().contains("예의상 한 인사"));
		assertTrue(trimmed.content().contains("민법 제741조"));
		assertTrue(trimmed.aiUsed());
	}

	@Test
	void 어느_문장인지_못_찾은_지적이_있으면_쓰지_않는다() {
		String content = "원고는 5만 원을 보내려다 0을 하나 더 눌러 50만 원을 보냈습니다. 다른 동기들 결혼식에는 모두 5만 원을 냈습니다. "
				+ "답장은 고맙다는 말에 예의상 한 인사였을 뿐 금액을 확인한 것이 아닙니다. 민법 제741조에 따라 45만 원은 돌려주어야 합니다.";
		LawyerAgent.Draft d = new LawyerAgent.Draft(content, "원고는 실수로 50만 원을 보냈습니다.", true);
		assertNull(LawyerAgent.withoutFlagged(d, List.of("피고가 여러 번 사과를 거부했다는 부분 - 기록에 없음")));
	}

	@Test
	void 빼고_나서_너무_짧아지면_쓰지_않는다() {
		String content = "원고는 실수를 알게 된 즉시 반환을 요구했습니다. 피고는 실수임을 이미 인정했습니다. 그러니 45만 원을 돌려주어야 합니다.";
		LawyerAgent.Draft d = new LawyerAgent.Draft(content, "45만 원을 돌려주어야 합니다.", true);
		assertNull(LawyerAgent.withoutFlagged(d, List.of(
				"'원고는 실수를 알게 된 즉시 반환을 요구했습니다' - 기록에 없음",
				"'피고는 실수임을 이미 인정했습니다' - 피고가 인정한 사실 없음")));
	}

	@Test
	void 지적에서_구절만_꺼낸다() {
		assertEquals("원고는 실수를 알게 된 즉시 반환을 요구했습니다",
				LawyerAgent.flaggedPhrase("'원고는 실수를 알게 된 즉시 반환을 요구했습니다' - 기록에 없음"));
		assertEquals("원고가 통장 정리를 통해 실수를 알게 된 즉시 반환을 요구했다",
				LawyerAgent.flaggedPhrase("원고가 통장 정리를 통해 실수를 알게 된 즉시 반환을 요구했다는 부분 - '즉시'라는 시점 단정은 기록에 없음."));
	}
}
