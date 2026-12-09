package com.ssafy.enjoytrip.batch.tasklet;

import java.io.IOException;
import java.time.LocalDateTime;

import org.springframework.batch.core.scope.context.ChunkContext;
import org.springframework.batch.core.step.StepContribution;
import org.springframework.batch.core.step.StepExecution;
import org.springframework.batch.core.step.tasklet.Tasklet;
import org.springframework.batch.infrastructure.repeat.RepeatStatus;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.batch.dao.NewsReportDao;
import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.pdf.NewsReportPdfRenderer;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Step 3. PDF 문서화 (F904)
 * 요약까지 끝난 리포트를 PDF 로 만들고(데이터셋 JSON 도 함께), 파일 이름을 DB 에 남겨 COMPLETED 로 바꿉니다.
 * PDF 를 쓰지 못하면 예외가 Step → Job 을 실패시키고, 리스너가 리포트를 FAILED 로 표시합니다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class RenderPdfTasklet implements Tasklet {

	public static final String PDF_FILE = "pdfFile";

	private final NewsReportDao reportDao;
	private final NewsReportPdfRenderer renderer;

	@Override
	public RepeatStatus execute(StepContribution contribution, ChunkContext chunkContext) throws IOException {
		StepExecution step = chunkContext.getStepContext().getStepExecution();
		int reportId = step.getJobExecution().getExecutionContext().getInt(CollectNewsTasklet.REPORT_ID);

		NewsReport report = reportDao.getReport(reportId);
		report.setRegions(reportDao.listRegions(reportId));
		report.setItems(reportDao.listItems(reportId));

		String pdfFile = renderer.render(report, LocalDateTime.now());
		renderer.writeDataset(report);
		reportDao.updatePdf(reportId, pdfFile, NewsReport.COMPLETED);
		contribution.incrementWriteCount(1);

		step.getExecutionContext().putString(PDF_FILE, pdfFile);
		log.info("[뉴스 리포트] #{} PDF 생성 완료: {}", reportId, pdfFile);
		return RepeatStatus.FINISHED;
	}
}
