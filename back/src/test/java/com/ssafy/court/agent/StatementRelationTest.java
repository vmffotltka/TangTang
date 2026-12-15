package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

/** 진술서에 남은 관계 호칭을 "상대방"으로 바꾸는 규칙 - 익명화 뒤 판사가 누구 얘기인지 헷갈리지 않게 합니다. */
class StatementRelationTest {

	@Test
	void 관계_호칭은_상대방으로_바뀐다() {
		assertEquals("상대방이 3주째 설거지를 미뤘다", ConsultAgent.relationToOther("룸메이트가 3주째 설거지를 미뤘다", "룸메이트"));
		assertEquals("상대방에게 말했다", ConsultAgent.relationToOther("룸메이트에게 말했다", " 룸메이트 "));
		assertEquals("상대방은 상대방을 탓했다", ConsultAgent.relationToOther("룸메이트는 룸메이트를 탓했다", "룸메이트"));
		assertEquals("상대방이 상대방과 상대방으로", ConsultAgent.relationToOther("동생이 동생과 동생으로", "동생"));
	}

	@Test
	void 호칭을_바꾸고_나면_아무_사실도_없는_항목은_뺀다() {
		// 실제 진술서 초안에 "상대방은 룸메이트이다" → "상대방은 본인의 상대방이다" 가 남은 일이 있었습니다.
		assertTrue(ConsultAgent.saysNothing("상대방은 본인의 상대방이다."));
		assertTrue(ConsultAgent.saysNothing("상대방과 본인은 상대방 관계입니다"));
		assertFalse(ConsultAgent.saysNothing("상대방이 일주일 전에 우산을 빌려 갔다."));
		assertFalse(ConsultAgent.saysNothing("본인이 내일 주겠다고 말했다."));
	}

	@Test
	void 관계가_없으면_그대로_둔다() {
		assertEquals("상대방이 늦었다", ConsultAgent.relationToOther("상대방이 늦었다", null));
		assertEquals("상대방이 늦었다", ConsultAgent.relationToOther("상대방이 늦었다", " "));
		assertNull(ConsultAgent.relationToOther(null, "룸메이트"));
	}
}
