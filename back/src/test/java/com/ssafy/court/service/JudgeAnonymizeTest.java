package com.ssafy.court.service;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.Map;

import org.junit.jupiter.api.Test;

/**
 * 판사에게 넘기는 진술서 · 변론의 호칭 통일 - "본인 · 상대방 · 원고 · 피고 · 의뢰인"을 당사자 A/B 로.
 * 실행 중 판사가 원고 진술의 "룸메이트가 미룬다"를 원고가 미룬다고 읽어 배심원과 반대로 판결한 일이 있어 넣은 처리입니다.
 */
class JudgeAnonymizeTest {

	// 원고가 B, 피고가 A 로 섞인 경우
	private static final Map<String, String> ALIASES = Map.of("P", "B", "D", "A");

	@Test
	void 원고_진술서의_본인과_상대방이_각각_B와_A가_된다() {
		assertEquals("[사실1] 당사자 A이 3주째 설거지를 하지 않았다.",
				TrialRecordService.anonymize("[사실1] 상대방이 3주째 설거지를 하지 않았다.", "P", ALIASES));
		assertEquals("[주장1] 당사자 B은 밀린 설거지를 원한다.",
				TrialRecordService.anonymize("[주장1] 본인은 밀린 설거지를 원한다.", "P", ALIASES));
	}

	@Test
	void 피고_변론의_원고_피고_의뢰인_호칭도_통일된다() {
		assertEquals("당사자 A의 야근 사정을 고려하면 당사자 B의 요구는 과합니다.",
				TrialRecordService.anonymize("의뢰인의 야근 사정을 고려하면 원고의 요구는 과합니다.", "D", ALIASES));
		assertEquals("당사자 A는 당사자 B 주장에 반박합니다.",
				TrialRecordService.anonymize("피고는 상대 측 주장에 반박합니다.", "D", ALIASES));
	}

	@Test
	void 별칭이_없으면_그대로() {
		assertEquals("원고는", TrialRecordService.anonymize("원고는", "P", null));
	}
}
