package com.ssafy.enjoytrip.controller;

import java.nio.file.Path;
import java.time.LocalDate;
import java.util.List;

import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.scheduler.NewsReportLauncher.LaunchResult;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.NewsReportService;

import lombok.RequiredArgsConstructor;

/** 여행 뉴스 데일리 리포트 (Spring Batch PJT) - 조회 · PDF 는 누구나, 바로 만들기는 관리자 */
@RestController
@RequestMapping("/api/reports")
@RequiredArgsConstructor
public class NewsReportRestController {

	private final NewsReportService reportService;

	public record ReportListResponse(boolean running, List<NewsReport> reports) {
	}

	@GetMapping
	public ReportListResponse list(@RequestParam(defaultValue = "20") int limit) {
		return new ReportListResponse(reportService.isRunning(), reportService.listReports(limit));
	}

	@GetMapping("/{reportId}")
	public NewsReport detail(@PathVariable int reportId) {
		return reportService.getReport(reportId);
	}

	/** 브라우저에서 바로 열리도록 inline */
	@GetMapping("/{reportId}/pdf")
	public ResponseEntity<Resource> pdf(@PathVariable int reportId) {
		Path file = reportService.getPdf(reportId);
		return ResponseEntity.ok()
				.contentType(MediaType.APPLICATION_PDF)
				.header(HttpHeaders.CONTENT_DISPOSITION, ContentDisposition.inline().filename(file.getFileName().toString()).build().toString())
				.body(new FileSystemResource(file));
	}

	/** 지금 바로 Job 실행 (관리자) - 수집 · AI 요약 · PDF 까지 수십 초 걸림. date(yyyy-MM-dd) 가 없으면 오늘 */
	@PostMapping("/run")
	public LaunchResult run(@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
		return reportService.run(user, date);
	}
}
