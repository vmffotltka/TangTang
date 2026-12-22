package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.Test;

/** 진술서 항목의 주체가 뒤바뀌거나, 의뢰인이 하지 않은 말을 사실로 옮긴 것을 찾아내는지 */
class StatementActorCheckTest {

	private static final List<String> SAID = List.of("기념일에 남자친구한테 에어팟을 줬는데 남자친구가 그걸 당근에 팔았어요.", "저도 그 에어팟을 당근에서 중고로 샀어요.");

	@Test
	void 근거_발언과_주어가_다르면_짚는다() {
		// 실제 사건: "내가 준 선물을 남자친구가 팔았다"가 "본인이 팔았다"로 뒤집혔습니다.
		String json = "{\"items\":[{\"type\":\"FACT\",\"quote\":\"남자친구가 그걸 당근에 팔았어요\",\"actor\":\"상대방\",\"content\":\"본인이 기념일 선물을 당근에 팔았다.\"},"
				+ "{\"type\":\"FACT\",\"quote\":\"저도 그 에어팟을 당근에서 중고로 샀어요\",\"actor\":\"본인\",\"content\":\"본인이 그 에어팟을 당근에서 중고로 샀다.\"}]}";
		List<String> problems = ConsultAgent.statementProblems(json, SAID);
		assertEquals(1, problems.size());
		assertTrue(problems.get(0).contains("상대방"));
	}

	@Test
	void 주어를_빼고_쓴_문장도_짚는다() {
		// 호칭을 상대방으로 바꾸면 "상대방이 준 에어팟을 당근에 팔았다"가 되어 판 사람이 뒤바뀝니다.
		String json = "{\"items\":[{\"type\":\"FACT\",\"quote\":\"남자친구가 그걸 당근에 팔았어요\",\"actor\":\"본인\",\"content\":\"여자친구가 준 에어팟을 당근에 팔았다.\"}]}";
		assertEquals(1, ConsultAgent.statementProblems(json, SAID).size());
	}

	@Test
	void 의뢰인이_하지_않은_말은_사실로_남기지_않는다() {
		String json = "{\"items\":[{\"type\":\"FACT\",\"quote\":\"남자친구가 사과하지 않았어요\",\"actor\":\"상대방\",\"content\":\"상대방이 사과하지 않았다.\"},"
				+ "{\"type\":\"CLAIM\",\"quote\":\"누가 더 잘못했는지 알고 싶어요\",\"actor\":\"본인\",\"content\":\"본인은 누가 더 잘못했는지 가리고 싶다.\"}]}";
		List<String> problems = ConsultAgent.statementProblems(json, SAID);
		assertEquals(1, problems.size(), "주장(CLAIM)은 근거 발언을 따지지 않습니다.");
		assertTrue(problems.get(0).contains("의뢰인이 한 말에 없습니다"));
	}

	@Test
	void 띄어쓰기나_문장부호가_달라도_같은_말로_본다() {
		assertTrue(ConsultAgent.saidBy("남자친구가 그걸  당근에 팔았어요!", SAID));
		assertFalse(ConsultAgent.saidBy("남자친구가 먼저 헤어지자고 했어요", SAID));
	}

	@Test
	void 연인_사이면_남자친구_여자친구도_상대방으로_바꾼다() {
		String content = "본인이 여자친구가 기념일에 준 에어팟을 당근에 팔았다.";
		for (String relation : ConsultAgent.relationNames("연인")) content = ConsultAgent.relationToOther(content, relation);
		assertEquals("본인이 상대방이 기념일에 준 에어팟을 당근에 팔았다.", content);
		assertEquals(List.of("룸메이트"), ConsultAgent.relationNames(" 룸메이트 "));
		assertTrue(ConsultAgent.relationNames(null).isEmpty());
	}

	@Test
	void 예전_형식이나_JSON이_아니면_문제없음으로_본다() {
		assertTrue(ConsultAgent.statementProblems("{\"items\":[{\"type\":\"FACT\",\"content\":\"상대방이 늦었다.\"}]}", SAID).isEmpty());
		assertTrue(ConsultAgent.statementProblems("진술서", SAID).isEmpty());
	}

	@Test
	void 의뢰인이_말한_금액과_상대의_말이_빠지면_짚는다() {
		// 실행 중 "탕수육 2만 원을 반씩 냈다"가 빠지고 "5천 원을 돌려받고 싶다"만 남았습니다.
		List<String> said = List.of("음식이 오자마자 동기가 소스를 부어 버렸어요. 항의했더니 '어차피 맛은 똑같잖아'라고 했어요. 탕수육은 2만 원이었고 반씩 냈어요.",
				"제 몫 중 5천 원을 돌려받고 싶어요.");
		String written = "상대방이 소스를 부었다. 상대방이 '어차피 맛은 똑같잖아'라고 말했다. 본인은 5천원을 돌려받고 싶다.";
		List<String> problems = ConsultAgent.omissions(written, said);
		assertEquals(1, problems.size());
		assertTrue(problems.get(0).contains("2만 원"));
		assertTrue(ConsultAgent.omissions(written + " 탕수육 값 2만원을 반씩 냈다.", said).isEmpty(), "띄어쓰기가 달라도 같은 금액");
		// 짧은 인용도 빠지면 짚습니다 - 실행 중 "동기도 '알았어'라고 했다"가 빠졌습니다.
		List<String> agreed = List.of("저는 찍먹이라고 분명히 말했고, 동기도 '알았어'라고 했어요.");
		assertEquals(1, ConsultAgent.omissions("본인이 찍먹이라고 말했다.", agreed).size());
		assertTrue(ConsultAgent.omissions("본인이 찍먹이라고 말했고 상대방이 '알았어'라고 답했다.", agreed).isEmpty());
	}
}
