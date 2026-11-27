package com.ssafy.enjoytrip.model.service;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.external.NewsCrawler;
import com.ssafy.enjoytrip.external.NewsFilter;
import com.ssafy.enjoytrip.model.dao.NewsDao;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.dto.NewsDto;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class NewsServiceImpl implements NewsService {

	private static final int LIST_LIMIT = 60;

	private final NewsDao newsDao;
	private final NewsCrawler newsCrawler;

	@Override
	public List<NewsDto> listNews(String region) {
		return newsDao.listNews(region, LIST_LIMIT);
	}

	@Override
	public List<String> listRegions() {
		List<String> saved = newsDao.listRegions();
		List<String> ordered = new ArrayList<>();
		NewsFilter.REGIONS.stream().map(NewsFilter.Region::name).filter(saved::contains).forEach(ordered::add);
		saved.stream().filter(r -> !ordered.contains(r)).sorted().forEach(ordered::add);
		return ordered;
	}

	@Override
	public LocalDateTime getLastCollectedAt() {
		return newsDao.getLastCollectedAt();
	}

	/**
	 * 크롤링은 몇 초씩 걸리므로 트랜잭션(DB 연결)을 잡지 않고 실행 - 저장은 insert 한 문장이라 그 자체로 원자적
	 * synchronized: 관리자가 수집 버튼을 연달아 눌러도 한 번에 하나씩
	 */
	@Override
	@Transactional(propagation = Propagation.NOT_SUPPORTED)
	public synchronized CollectResult collect(MemberDto admin) {
		if (admin == null) throw ServiceException.unauthorized();
		if (!admin.isAdmin()) throw ServiceException.forbidden("관리자만 뉴스를 수집할 수 있습니다.");

		NewsCrawler.CrawlResult crawled = newsCrawler.crawl();
		List<NewsDto> picked = NewsFilter.select(crawled.results(), newsDao.listRecentTitles(200));
		int inserted = picked.isEmpty() ? 0 : newsDao.insertNews(picked);
		return new CollectResult(crawled.sourceName(), picked.size(), inserted);
	}
}
