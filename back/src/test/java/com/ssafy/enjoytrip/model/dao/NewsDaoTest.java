package com.ssafy.enjoytrip.model.dao;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.LocalDate;
import java.util.List;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.model.dto.NewsDto;

/** NewsDao (MyBatis 매퍼) - 테스트마다 롤백 */
@SpringBootTest
@Transactional
class NewsDaoTest {

	@Autowired
	NewsDao newsDao;

	private static NewsDto news(String url, String sidoCode) {
		NewsDto n = new NewsDto();
		n.setTitle("테스트 기사 " + "가".repeat(400)); // 300자로 잘림
		n.setUrl(url);
		n.setSidoCode(sidoCode);
		n.setSummary(null);
		n.setPublishDate(LocalDate.now().plusYears(1)); // 목록 맨 앞에 오도록
		return n;
	}

	@Test
	@DisplayName("insertNews(foreach, insert ignore): 같은 URL 은 건너뛰고 새로 저장한 건수만")
	void insertIgnore() {
		List<NewsDto> list = List.of(news("https://test.example/news/1", "11"), news("https://test.example/news/2", "26"));
		assertEquals(2, newsDao.insertNews(list));
		assertEquals(0, newsDao.insertNews(list));

		NewsDto first = newsDao.listNews("", 1).getFirst();
		assertTrue(first.getUrl().startsWith("https://test.example/news/"));
		assertEquals(300, first.getTitle().length());
		assertEquals("", first.getSummary());
		assertNotNull(first.getRegion()); // sido 조인
	}

	@Test
	@DisplayName("listNews: 지역 이름으로 거르기 (<where> + <if>)")
	void byRegion() {
		newsDao.insertNews(List.of(news("https://test.example/news/3", "26")));
		List<NewsDto> busan = newsDao.listNews("부산", 100);
		assertFalse(busan.isEmpty());
		assertTrue(busan.stream().allMatch(n -> "부산".equals(n.getRegion())));
		assertTrue(newsDao.listRegions().contains("부산"));
		assertNotNull(newsDao.getLastCollectedAt());
		assertEquals(1, newsDao.listRecentTitles(1).size());
	}
}
