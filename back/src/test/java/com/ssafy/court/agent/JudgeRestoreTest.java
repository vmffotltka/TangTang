package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.Map;

import org.junit.jupiter.api.Test;

/** 판사가 A/B 로 쓴 판결문을 원고/피고로 되돌릴 때 조사와 근거 표기까지 자연스럽게 바뀌는지 확인합니다. */
class JudgeRestoreTest {

	// 원고는 B, 피고는 A 로 가린 경우
	private static final Map<String, String> ALIASES = Map.of("P", "B", "D", "A");

	@Test
	void 이긴_쪽에게_의무를_지운_판결은_다시_쓴다() {
		org.junit.jupiter.api.Assertions.assertThrows(IllegalArgumentException.class, () -> JudgeAgent.checkDuty("A", "A"));
		org.junit.jupiter.api.Assertions.assertDoesNotThrow(() -> JudgeAgent.checkDuty("A", "B"));
		org.junit.jupiter.api.Assertions.assertDoesNotThrow(() -> JudgeAgent.checkDuty("SETTLE", "BOTH"));
		org.junit.jupiter.api.Assertions.assertDoesNotThrow(() -> JudgeAgent.checkDuty("B", ""));
	}

	@Test
	void 이유와_반대로_뒤집힌_판결은_다시_쓴다() {
		// 반반 피자 사건: 이유는 원고(A) 요구가 정당하다는데 ruling 은 B
		org.junit.jupiter.api.Assertions.assertNotNull(JudgeAgent.reasonMismatch("B", "A"));
		org.junit.jupiter.api.Assertions.assertNull(JudgeAgent.reasonMismatch("A", " a "));
		org.junit.jupiter.api.Assertions.assertNull(JudgeAgent.reasonMismatch("A", "SETTLE"));
		org.junit.jupiter.api.Assertions.assertNull(JudgeAgent.reasonMismatch("SETTLE", "A"));
		org.junit.jupiter.api.Assertions.assertNull(JudgeAgent.reasonMismatch("B", null));
	}

	@Test
	void 탕탕_미션은_진_쪽이_한다() {
		// 원고 승소인데 원고가 미션을 하면 원고 · 피고를 맞바꿉니다.
		assertEquals("☔ 피고는 원고에게 우산을 내일 아침까지 반납하기!",
				JudgeAgent.missionFor("P", "☔ 원고는 피고에게 우산을 내일 아침까지 반납하기!"));
		assertEquals("🧽 피고가 설거지 인증샷 올리기", JudgeAgent.missionFor("P", "🧽 피고가 설거지 인증샷 올리기"));
		assertEquals("🍜 원고는 피고에게 야식 쏘기", JudgeAgent.missionFor("D", "🍜 원고는 피고에게 야식 쏘기"));
		assertEquals("🍜 원고에게 피고가 야식 쏘기", JudgeAgent.missionFor("P", "🍜 원고에게 피고가 야식 쏘기"));
		assertEquals("🤝 원고와 피고가 같이 커피", JudgeAgent.missionFor("SETTLE", "🤝 원고와 피고가 같이 커피"));
		assertEquals("☕ 진 쪽이 커피 쏘기", JudgeAgent.missionFor("P", "☕ 진 쪽이 커피 쏘기"));
	}

	@Test
	void 당사자_별칭과_조사를_원고_피고에_맞게_고친다() {
		assertEquals("피고가 설거지를 미뤘고 원고는 불편을 겪었다",
				JudgeAgent.restore("당사자 A이 설거지를 미뤘고 당사자 B은 불편을 겪었다", ALIASES));
		assertEquals("피고를 원고와 함께 피고로 본다",
				JudgeAgent.restore("당사자 A을 당사자 B과 함께 당사자A으로 본다", ALIASES));
	}

	@Test
	void 근거_표기의_맨_A_B도_바꾼다() {
		assertEquals("책임 회피로 볼 수 있다. (원고의 [증거1], 피고 측 [사실2])",
				JudgeAgent.restore("책임 회피로 볼 수 있다. (B의 [증거1], A 측 [사실2])", ALIASES));
	}

	@Test
	void 줄여_쓴_당사와_에게_같은_조사도_바꾼다() {
		// 실제 판결에서 나온 형태 - "당사 A는 당사 B에게 커피 한 잔을 산다"
		assertEquals("피고는 원고에게 커피 한 잔을 사고, 원고도 피고에서 받은 것을 돌려준다",
				JudgeAgent.restore("당사 A는 당사 B에게 커피 한 잔을 사고, B도 A에서 받은 것을 돌려준다", ALIASES));
	}

	@Test
	void 영문_단어나_조사_없는_A는_그대로_둔다() {
		assertEquals("A4 용지와 Plan B, 그리고 A 이번 일", JudgeAgent.restore("A4 용지와 Plan B, 그리고 A 이번 일", ALIASES));
		assertEquals("", JudgeAgent.restore(null, ALIASES));
	}
}
