package com.ssafy.enjoytrip.model.service;

import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;

import org.springframework.stereotype.Service;

import com.ssafy.enjoytrip.batch.dao.NewsReportDao;
import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.pdf.NewsReportPdfRenderer;
import com.ssafy.enjoytrip.batch.scheduler.NewsReportLauncher;
import com.ssafy.enjoytrip.batch.scheduler.NewsReportLauncher.LaunchResult;
import com.ssafy.enjoytrip.batch.tasklet.NewsReportJobParams;
import com.ssafy.enjoytrip.exception.ServiceException;
import com.ssafy.enjoytrip.model.dto.MemberDto;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class NewsReportServiceImpl implements NewsReportService {

	private static final int MAX_LIST = 60;

	private final NewsReportDao reportDao;
	private final NewsReportLauncher launcher;
	private final NewsReportPdfRenderer renderer;

	@Override
	public List<NewsReport> listReports(int limit) {
		return reportDao.listReports(Math.max(1, Math.min(limit, MAX_LIST)));
	}

	@Override
	public NewsReport getReport(int reportId) {
		NewsReport report = reportDao.getReport(reportId);
		if (report == null) throw ServiceException.notFound("리포트를 찾을 수 없습니다.");
		report.setRegions(reportDao.listRegions(reportId));
		report.setItems(reportDao.listItems(reportId));
		return report;
	}

	@Override
	public Path getPdf(int reportId) {
		NewsReport report = reportDao.getReport(reportId);
		if (report == null || report.getPdfFile() == null) throw ServiceException.notFound("PDF 가 아직 만들어지지 않았습니다.");
		Path dir = renderer.getDir().toAbsolutePath().normalize();
		Path file = dir.resolve(report.getPdfFile()).normalize();
		if (!file.startsWith(dir) || !Files.isRegularFile(file)) throw ServiceException.notFound("PDF 파일이 없습니다.");
		return file;
	}

	@Override
	public boolean isRunning() {
		return launcher.isRunning();
	}

	@Override
	public LaunchResult run(MemberDto admin, LocalDate date) {
		if (admin == null) throw ServiceException.unauthorized();
		if (!admin.isAdmin()) throw ServiceException.forbidden("관리자만 리포트를 만들 수 있습니다.");
		LocalDate today = LocalDate.now(ZoneId.of("Asia/Seoul"));
		if (date != null && date.isAfter(today)) throw ServiceException.badRequest("기준일은 오늘 이전이어야 합니다.");
		return launcher.launch(date == null ? today : date, NewsReportJobParams.MANUAL);
	}
}
