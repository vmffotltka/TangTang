package com.ssafy.court.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.Test;

import com.ssafy.court.dao.CaseDao;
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
		return new FactSlotService(mock(StatementDao.class), cases);
	}

	@Test
	void relationFromTheCaseFillsWho() {
		FactSlotService facts = service("룸메이트");
		assertThat(facts.knownRelation(1L)).isEqualTo("룸메이트");
		assertThat(facts.missingSlots(1L, "D")).isEqualTo(List.of("WHEN", "WHAT", "QUOTE", "WANT"));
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
	void whatKeepsEarlierFactsWhenTheModelOverwrites() {
		String first = "야근 때문에 깜빡했다. 상대방에게 '내일 준다'고 말했다.";
		assertThat(FactSlotService.accumulate(first, "이번 주말에 돌려주겠다고 했다.")).isEqualTo(first + " 이번 주말에 돌려주겠다고 했다.");
		assertThat(FactSlotService.accumulate(first, first + " 주말에 준다.")).isEqualTo(first + " 주말에 준다.");
		assertThat(FactSlotService.accumulate(first, "내일 준다")).isEqualTo(first);
		assertThat(FactSlotService.accumulate(null, "처음")).isEqualTo("처음");
	}

	@Test
	void withoutRelationWhoIsStillAsked() {
		assertThat(service(" ").knownRelation(1L)).isNull();
		assertThat(service(null).missingSlots(1L, "P")).contains("WHO");
	}
}
