package com.ssafy.court.agent;

import static org.junit.jupiter.api.Assertions.*;

import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;

import com.ssafy.court.common.JsonUtil;

class EvidenceDeskTest {

	@Test
	void keepsOnlyCandidatesTheModelPickedOnceEach() {
		List<Map<String, Object>> candidates = List.of(Map.of("ref", "민법 제613조", "title", "차용물의 반환시기"), Map.of("ref", "민법 제609조", "title", "사용대차의 의의"));
		var picks = JsonUtil.tree("{\"laws\":[{\"ref\":\"민법 제613조\",\"plain\":\"빌린 물건은 약속한 때 돌려줍니다.\"},{\"ref\":\"민법 제613조\"},{\"ref\":\"민법 제1조\",\"plain\":\"지어낸 조문\"}]}").path("laws");
		var chosen = EvidenceDesk.chosen(picks, "ref", candidates, 3);
		assertEquals(1, chosen.size());
		assertEquals("빌린 물건은 약속한 때 돌려줍니다.", chosen.get(0).get("plain"));
		assertEquals("차용물의 반환시기", chosen.get(0).get("title"));
	}
}
