package com.ssafy.enjoytrip.model.service;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import com.ssafy.enjoytrip.model.dto.WorldcupDto.StartRequest;
import com.ssafy.enjoytrip.model.dto.WorldcupDto.VoteRequest;

/** 로컬 설정의 실제 모델로만 실행: -Dworldcup.live=true */
@SpringBootTest
@EnabledIfSystemProperty(named = "worldcup.live", matches = "true")
class WorldcupAiLiveTest {

	@Autowired
	WorldcupService service;

	@Test
	void selectsThirtyTwoStoredPlacesAndExplainsActualChoices() {
		var tournament = service.start(new StartRequest(WorldcupCandidateTest.choices(), "", 32));
		assertTrue(tournament.state().aiUsed(), "실제 모델의 후보 선별이 검증을 통과해야 합니다.");
		assertEquals(32, tournament.selection().candidates().stream().map(c -> c.contentId()).distinct().count());
		for (int i = 0; i < 31; i++) tournament.choose(new VoteRequest(tournament.id(), i, tournament.state().left().contentId()));
		var report = service.report(tournament);
		assertTrue(report.aiUsed(), "실제 모델이 취향 리포트를 생성해야 합니다.");
		assertEquals(31, report.matches().size());
		assertEquals(32, report.standings().size());
		assertEquals(1, report.standings().stream().filter(s -> s.rank() == 1).count());
		System.out.println("WORLDCUP_LIVE: size=" + report.size() + ", selectionAi=" + report.selectionAiUsed() + ", reportAi=" + report.aiUsed() + ", winner=" + report.winner().title());
	}
}
