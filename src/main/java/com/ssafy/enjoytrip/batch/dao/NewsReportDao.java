package com.ssafy.enjoytrip.batch.dao;

import java.time.LocalDate;
import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.domain.NewsReportItem;
import com.ssafy.enjoytrip.batch.domain.NewsReportRegion;

/** news_report · news_report_region · news_report_item - SQL 은 resources/mappers/news-report.xml */
@Mapper
public interface NewsReportDao {

	/** 수집 Step 이 리포트 행을 만듦 (reportId 를 채워 줌) */
	int insertReport(NewsReport report);

	/**
	 * 리포트에 담을 기사 고르기: 기준일까지 lookbackDays 일 안에 발행된 기사를 지역마다 최신 perRegion 건
	 * (MySQL 8 윈도 함수 ROW_NUMBER). 담은 건수를 돌려줍니다.
	 */
	int insertItems(@Param("reportId") int reportId, @Param("fromDate") LocalDate fromDate,
			@Param("toDate") LocalDate toDate, @Param("perRegion") int perRegion);

	int updateArticleCount(@Param("reportId") int reportId, @Param("articleCount") int articleCount);

	/** 지역 순서(sido.sort_order) → 최신 기사 순 */
	List<NewsReportItem> listItems(int reportId);

	int updateItemOneLine(@Param("reportId") int reportId, @Param("newsId") int newsId, @Param("oneLine") String oneLine);

	int insertRegions(@Param("regions") List<NewsReportRegion> regions);

	List<NewsReportRegion> listRegions(int reportId);

	/** 요약 Step 결과: headline · overview · overview_en · ai_used · ai_message · status */
	int updateSummary(NewsReport report);

	int updatePdf(@Param("reportId") int reportId, @Param("pdfFile") String pdfFile, @Param("status") String status);

	/** Job 이 실패하면 리스너가 FAILED 로 (이미 COMPLETED 면 바꾸지 않음) */
	int markFailed(@Param("reportId") int reportId, @Param("errorMessage") String errorMessage);

	NewsReport getReport(int reportId);

	/** 최근 리포트부터 */
	List<NewsReport> listReports(int limit);
}
