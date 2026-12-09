package com.ssafy.enjoytrip.model.service;

import java.nio.file.Path;
import java.time.LocalDate;
import java.util.List;

import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.scheduler.NewsReportLauncher.LaunchResult;
import com.ssafy.enjoytrip.model.dto.MemberDto;

/** 여행 뉴스 데일리 리포트 (Spring Batch 결과) 조회 · 관리자 실행 */
public interface NewsReportService {

	List<NewsReport> listReports(int limit);

	/** 지역별 요약 · 기사까지 */
	NewsReport getReport(int reportId);

	/** 만들어진 PDF 파일 (없으면 404) */
	Path getPdf(int reportId);

	boolean isRunning();

	/** 관리자가 지금 바로 Job 실행 (date 가 null 이면 오늘) */
	LaunchResult run(MemberDto admin, LocalDate date);
}
