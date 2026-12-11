package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.Map;

import org.junit.jupiter.api.Test;

/** 판사가 A/B 로 쓴 판결문을 원고/피고로 되돌릴 때 조사와 근거 표기까지 자연스럽게 바뀌는지 확인합니다. */
class JudgeRestoreTest {

	// 원고는 B, 피고는 A 로 가린 경우
	private static final Map<String, String> ALIASES = Map.of("P", "B", "D", "A");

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
