package com.ssafy.court.batch;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.Test;

import com.ssafy.court.batch.tasklet.NewsRules;

/** 뉴스 가공 규칙 (F902) - 2026-12-09 실제 수집 기사 제목으로 확인한 사례 */
class NewsRulesTest {

	@Test
	void 생활장면과_논쟁신호가_모두_있어야_통과() {
		assertNull(NewsRules.rejectReason("이제 마곡역 일대서 담배 못핀다···내년 3월부터 적발 시 과태료 10만원", "흡연 금연구역"));
		assertNull(NewsRules.rejectReason("식당·카페 스며든 AI 음원 “익숙한 듯 찝찝해”…‘구분할 권리’ 찾는 청취자들", ""));
		assertEquals("주제 무관", NewsRules.rejectReason("항일 음악부터 지역 예술까지 유품 2300여점 기증", ""));
		assertEquals("논쟁 요소 없음", NewsRules.rejectReason("아파트 단지에 새 놀이터 문 열어", ""));
	}

	@Test
	void 정치_사건사고_민감사안_광고는_거름() {
		assertEquals("정치", NewsRules.rejectReason("국회, 층간소음 규제 법안 논란", ""));
		assertEquals("사건사고", NewsRules.rejectReason("교통사고 목격한 의료진, 부상자 응급처치", "버스"));
		assertEquals("민감·법적 사안", NewsRules.rejectReason("유족도 못 듣게 선고, 항의하자 판결문 보라는 법원", "좌석"));
		assertEquals("광고·홍보", NewsRules.rejectReason("[광고] 배달앱 할인 이벤트 논란", ""));
	}

	@Test
	void 제목이_거의_같으면_중복() {
		assertTrue(NewsRules.isDuplicate("마곡역 일대 금연구역 지정, 과태료 10만원", List.of("마곡역 일대 금연구역 지정…과태료 10만원")));
		assertFalse(NewsRules.isDuplicate("마곡역 일대 금연구역 지정", List.of("식당 AI 음원 논란")));
	}

	@Test
	void 본문_정제() {
		String body = "강서구, 마곡역 일대 금연구역 지정 서울 강서구 마곡역 일대 공유지 금연구역 위치도. 강서구 제공 서울 강서구가 금연구역을 지정했다. 홍길동 기자 hong@example.com 무단 전재 및 재배포 금지";
		String s = NewsRules.cleanBody(body);
		assertFalse(s.contains("제공"), s);
		assertFalse(s.contains("@"), s);
		assertFalse(s.contains("무단"), s);
		assertTrue(s.contains("금연구역을 지정했다"), s);
	}
}
