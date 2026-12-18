package com.ssafy.court.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.Test;

import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.ConsultDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.TrialCase;

/** 사건 접수 때 적은 관계는 이미 아는 "누가"라서, 상담에서 다시 묻지 않습니다. */
class FactSlotRelationTest {

	private FactSlotService service(String relation) {
		CaseDao cases = mock(CaseDao.class);
		TrialCase c = new TrialCase();
		c.setCaseId(1L);
		c.setRelation(relation);
		when(cases.findById(1L)).thenReturn(c);
		return new FactSlotService(mock(StatementDao.class), cases, mock(ConsultDao.class));
	}

	@Test
	void relationFromTheCaseFillsWho() {
		FactSlotService facts = service("룸메이트");
		assertThat(facts.knownRelation(1L)).isEqualTo("룸메이트");
		assertThat(facts.missingSlots(1L, "D")).isEqualTo(List.of("WHEN", "WHAT", "WANT")); // 상대의 말은 선택
	}

	@Test
	void clientsOwnWordsAreNotTheOpponentsQuote() {
		// 실제 상담에서 피고 본인의 "내일 준다"가 "상대의 말"에 저장돼 변론에서 누가 한 말인지 뒤집혔습니다.
		assertThat(FactSlotService.clientsOwnWords("룸메이트에게 '내일 준다'고 분명히 말했다.", "룸메이트")).isTrue();
		assertThat(FactSlotService.clientsOwnWords("제가 내일 준다고 했어요", null)).isTrue();
		assertThat(FactSlotService.clientsOwnWords("본인이 '주말에 줄게'라고 약속했다", "룸메이트")).isTrue();
		assertThat(FactSlotService.clientsOwnWords("룸메이트가 저에게 '내일 줄게'라고 말했다", "룸메이트")).isFalse();
		assertThat(FactSlotService.clientsOwnWords("내일 준다고 해 놓음", "룸메이트")).isFalse();
		assertThat(FactSlotService.clientsOwnWords("상대방이 '바빠서 그래'라고 했다", null)).isFalse();
	}

	@Test
	void clientsPresentFeelingIsNotTheOpponentsQuote() {
		// 2026-12-18 졸업식 상담: "기억이 잘 안 나네요. 그냥 말도 섞기 싫습니다" 가 동생의 말로 저장됐습니다.
		List<String> client = List.of("저랑 동생 관계인데 졸업식 때 동생이 게임하느라 안 왔어요. 강력한 처벌을 원합니다.",
				"기억이 잘 안 나네요. 그냥 말도 섞기 싫습니다");
		assertThat(FactSlotService.unattributedClientWords("그냥 말도 섞기 싫습니다.", client)).isTrue();
		assertThat(FactSlotService.unattributedClientWords("말도 섞기 싫다", client)).isTrue(); // 끝을 바꿔 저장해도
		assertThat(FactSlotService.unattributedClientWords("강력한 처벌을 원합니다", client)).isTrue();
		// 상대가 했다고 밝힌 말, 풀어 쓴 말은 그대로 저장
		List<String> quoted = List.of("동생이 '게임 한 판만 더 하고 갈게'라고 했어요", "걔가 귀찮대요", "룸메가 내일 준다고 하더라고요");
		assertThat(FactSlotService.unattributedClientWords("게임 한 판만 더 하고 갈게", quoted)).isFalse();
		assertThat(FactSlotService.unattributedClientWords("귀찮다", quoted)).isFalse();
		assertThat(FactSlotService.unattributedClientWords("내일 준다", quoted)).isFalse();
		assertThat(FactSlotService.unattributedClientWords("졸업식은 별거 아니잖아", client)).isFalse();
	}

	@Test
	void wishMustComeFromTheClient() {
		// 비교 시험: "케이크를 말없이 먹었어요" 에 모델이 "사과받고 싶다"를 지어 저장
		List<String> cake = List.of("회사 공용 냉장고에 넣어둔 제 조각 케이크를 옆자리 동료가 말없이 먹었어요. 포장지에 이름도 써 놨는데요.");
		assertThat(FactSlotService.unstatedWish("사과받고 싶다", cake)).isTrue();
		assertThat(FactSlotService.unstatedWish("돈을 돌려받고 싶다", List.of("50만원 빌려줬는데 석 달째 '곧 줄게' 소리만 해요"))).isTrue();
		// 의뢰인이 말한 바람 · 의뢰인 말 그대로(규칙 기반 상담)는 저장
		assertThat(FactSlotService.unstatedWish("강력한 처벌을 원한다", List.of("졸업식을 안 왔어요. 강력한 처벌을 원합니다."))).isFalse();
		assertThat(FactSlotService.unstatedWish("돌려줄 생각이 없다", List.of("저는 돌려줄 생각이 없어요."))).isFalse();
		assertThat(FactSlotService.unstatedWish("커피 한 잔", List.of("커피 한 잔"))).isFalse();
	}

	@Test
	void whatKeepsEarlierFactsWhenTheModelOverwrites() {
		String first = "야근 때문에 깜빡했다. 상대방에게 '내일 준다'고 말했다.";
		assertThat(FactSlotService.accumulate(first, "이번 주말에 돌려주겠다고 했다.")).isEqualTo(first + " 이번 주말에 돌려주겠다고 했다.");
		assertThat(FactSlotService.accumulate(first, first + " 주말에 준다.")).isEqualTo(first + " 주말에 준다.");
		assertThat(FactSlotService.accumulate(first, "내일 준다")).isEqualTo(first);
		assertThat(FactSlotService.accumulate(null, "처음")).isEqualTo("처음");
		// 원하는 결과도 같은 방식 - 나중 감정이 앞의 바람을 지우지 않음
		assertThat(FactSlotService.accumulate("강력한 처벌을 원한다", "말도 섞기 싫다")).isEqualTo("강력한 처벌을 원한다. 말도 섞기 싫다");
	}

	@Test
	void withoutRelationWhoIsStillAsked() {
		assertThat(service(" ").knownRelation(1L)).isNull();
		assertThat(service(null).missingSlots(1L, "P")).contains("WHO");
	}
}
