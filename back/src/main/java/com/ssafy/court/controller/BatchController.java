package com.ssafy.court.controller;

import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.Login;
import com.ssafy.court.batch.dao.NewsDao;
import com.ssafy.court.batch.dao.WeeklyReportDao;
import com.ssafy.court.batch.domain.NewsSource;
import com.ssafy.court.batch.domain.WeeklyReport;
import com.ssafy.court.batch.pdf.BatchOutput;
import com.ssafy.court.batch.scheduler.BatchLauncher;
import com.ssafy.court.batch.service.TodayCaseRegistrar;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.service.DebateService;
import com.ssafy.court.common.ApiException;

import lombok.RequiredArgsConstructor;

/** 주간 판례집 목록 · 다운로드 (F25) · 관리자 배치 즉시 실행 · 오늘의 사건 후보 검토 */
@RestController
@RequiredArgsConstructor
public class BatchController {

	private final WeeklyReportDao weeklyReportDao;
	private final BatchOutput output;
	private final BatchLauncher launcher;
	private final NewsDao newsDao;
	private final TodayCaseRegistrar registrar;
	private final DebateService debateService;

	@GetMapping("/api/reports/weekly")
	public List<WeeklyReport> weeklyReports() {
		return weeklyReportDao.findAll();
	}

	@GetMapping("/api/reports/weekly/{id}/pdf")
	public ResponseEntity<Resource> download(@PathVariable long id) {
		WeeklyReport r = weeklyReportDao.findById(id);
		if (r == null) throw ApiException.notFound("주간 판례집");
		Path file = output.resolve(r.getPdfPath());
		if (!Files.exists(file)) throw ApiException.notFound("PDF 파일");
		return ResponseEntity.ok().contentType(MediaType.APPLICATION_PDF)
				.header(HttpHeaders.CONTENT_DISPOSITION, ContentDisposition.inline().filename(r.getPdfPath()).build().toString())
				.body(new FileSystemResource(file));
	}

	@GetMapping("/api/admin/batch/jobs")
	public List<String> jobs(@Login(admin = true) AuthMember admin) {
		return launcher.jobNames();
	}

	/** 관리자 즉시 실행 - date(선택): 기준일 (주간 판례집은 그 날짜가 속한 주) */
	@PostMapping("/api/admin/batch/{job}/run")
	public BatchLauncher.Result run(@PathVariable String job, @Login(admin = true) AuthMember admin,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
		return launcher.runManual(job, date);
	}

	@GetMapping("/api/admin/batch/output")
	public Map<String, Object> outputDir(@Login(admin = true) AuthMember admin) {
		return Map.of("dir", output.dir().toString());
	}

	/** 오늘의 사건 후보 - status: REVIEW(규칙 후보, 검토 대기) · CONVERTED · REGISTERED · REJECTED · FAILED */
	@GetMapping("/api/admin/news")
	public List<NewsSource> news(@Login(admin = true) AuthMember admin, @RequestParam(defaultValue = "REVIEW") String status) {
		return newsDao.findRecentByStatus(status);
	}

	/** 검토 대기 후보를 공개 사건으로 등록하고 1라운드 변론을 시작합니다. */
	@PostMapping("/api/admin/news/{id}/approve")
	public Map<String, Object> approve(@PathVariable long id, @Login(admin = true) AuthMember admin) {
		NewsSource n = newsDao.findById(id);
		if (n == null) throw ApiException.notFound("뉴스 후보");
		if (!List.of("REVIEW", "CONVERTED").contains(n.getStatus()) || n.getIssueCandidate() == null) {
			throw ApiException.badRequest("검토 대기 중인 후보만 등록할 수 있습니다.");
		}
		TrialCase tc = registrar.register(n);
		debateService.startAsync(tc.getCaseId());
		return Map.of("caseId", tc.getCaseId(), "caseNo", tc.getCaseNo());
	}

	@PostMapping("/api/admin/news/{id}/reject")
	public void rejectNews(@PathVariable long id, @Login(admin = true) AuthMember admin) {
		newsDao.reject(id, "관리자 반려");
	}
}
