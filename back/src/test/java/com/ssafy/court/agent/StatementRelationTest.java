package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;
import java.util.Map;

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

	@Test
	void 꾸밈말이_붙은_관계는_끝_낱말도_바꾼다() {
		// 관계 "회사 입사 동기"인데 진술서에는 "동기가 계속 화를 냈다"로 남았습니다.
		List<String> names = ConsultAgent.relationNames("회사 입사 동기");
		assertTrue(names.contains("동기"));
		String out = "본인이 미안하다고 했지만 동기가 계속 화를 냈다.";
		for (String r : names) out = ConsultAgent.relationToOther(out, r);
		assertEquals("본인이 미안하다고 했지만 상대방이 계속 화를 냈다.", out);
		assertFalse(ConsultAgent.relationNames("친구 사이").contains("사이"));
	}

	@Test
	void 의뢰인이_말했으면_슬롯_메모는_진술서에_넘기지_않는다() {
		// 실행 중 피고 상담 메모 "대학 동기 결혼식에 50만 원을 받음"(원고 요약의 시점)이 진술서를 "본인이 상대방 결혼식에서 받았다"로 뒤집었습니다.
		Map<String, String> slots = Map.of("WHAT", "대학 동기 결혼식에 50만 원의 축의금을 받음");
		assertTrue(ConsultAgent.slotsForDraft(slots, List.of("대학 동기가 제 결혼식에 50만 원을 보냈어요.")).isEmpty());
		assertEquals(slots, ConsultAgent.slotsForDraft(slots, List.of()));
		assertEquals(slots, ConsultAgent.slotsForDraft(slots, List.of(" ")));
	}

	@Test
	void 여러_사람을_가리키는_호칭은_그대로_둔다() {
		assertEquals("본인이 다른 동기들 결혼식에는 5만 원을 냈다", ConsultAgent.relationToOther("본인이 다른 동기들 결혼식에는 5만 원을 냈다", "동기"));
		assertEquals("상대방이 동기들 앞에서 말했다", ConsultAgent.relationToOther("동기가 동기들 앞에서 말했다", "동기"));
	}
}
