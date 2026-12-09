package com.ssafy.enjoytrip.batch.pdf;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.jsoup.Jsoup;
import org.jsoup.helper.W3CDom;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.openhtmltopdf.outputdevice.helper.BaseRendererBuilder.FontStyle;
import com.openhtmltopdf.pdfboxout.PdfRendererBuilder;
import com.ssafy.enjoytrip.batch.domain.NewsReport;
import com.ssafy.enjoytrip.batch.domain.NewsReportItem;
import com.ssafy.enjoytrip.batch.domain.NewsReportRegion;
import com.ssafy.enjoytrip.util.JsonUtil;

import lombok.extern.slf4j.Slf4j;

/**
 * 리포트 → PDF (F904) - HTML(+CSS) 을 만들고 Openhtmltopdf 로 PDF 를 씁니다.
 * 한글은 resources/fonts 의 나눔고딕(SIL OFL)을 PDF 에 내장(subset)하므로 어느 PC 에서 열어도 같게 보입니다.
 * 같은 폴더에 리포트 데이터셋(JSON)도 남깁니다.
 */
@Slf4j
@Component
public class NewsReportPdfRenderer {

	private static final String FONT = "NanumGothic";
	private static final DateTimeFormatter FILE_DATE = DateTimeFormatter.ofPattern("yyyyMMdd");
	private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

	private final Path dir;

	public NewsReportPdfRenderer(@Value("${report.dir:}") String reportDir) {
		this.dir = reportDir == null || reportDir.isBlank()
				? Paths.get(System.getProperty("user.home"), "enjoytrip-report")
				: Paths.get(reportDir.strip());
	}

	public Path getDir() {
		return dir;
	}

	/** enjoytrip-news-20261209-12.pdf */
	public static String fileName(NewsReport report, String extension) {
		return "enjoytrip-news-" + report.getReportDate().format(FILE_DATE) + "-" + report.getReportId() + "." + extension;
	}

	/** PDF 를 쓰고 파일 이름을 돌려줍니다. 다 쓴 뒤 이름을 바꿔, 쓰다 만 파일이 내려받아지지 않게 합니다. */
	public String render(NewsReport report, LocalDateTime generatedAt) throws IOException {
		Files.createDirectories(dir);
		String name = fileName(report, "pdf");
		Path temp = Files.createTempFile(dir, "rendering-", ".pdf");
		try (OutputStream out = Files.newOutputStream(temp)) {
			PdfRendererBuilder builder = new PdfRendererBuilder();
			builder.useFastMode();
			builder.useFont(() -> font("NanumGothic-Regular.ttf"), FONT, 400, FontStyle.NORMAL, true);
			builder.useFont(() -> font("NanumGothic-Bold.ttf"), FONT, 700, FontStyle.NORMAL, true);
			builder.withW3cDocument(new W3CDom().fromJsoup(Jsoup.parse(html(report, generatedAt))), "/");
			builder.toStream(out);
			builder.run();
		} catch (IOException | RuntimeException e) {
			Files.deleteIfExists(temp);
			throw e;
		}
		Files.move(temp, dir.resolve(name), StandardCopyOption.REPLACE_EXISTING);
		log.info("뉴스 리포트 PDF: {}", dir.resolve(name));
		return name;
	}

	/** 리포트에 담은 데이터셋 (기사 · 지역 요약 · AI 결과) - 제출용 · 재현용 */
	public String writeDataset(NewsReport report) throws IOException {
		Files.createDirectories(dir);
		Map<String, Object> data = new LinkedHashMap<>();
		data.put("reportId", report.getReportId());
		data.put("reportDate", report.getReportDate().toString());
		data.put("sourceName", report.getSourceName());
		data.put("collectMessage", report.getCollectMessage());
		data.put("foundCount", report.getFoundCount());
		data.put("insertedCount", report.getInsertedCount());
		data.put("headline", report.getHeadline());
		data.put("overview", report.getOverview());
		data.put("overviewEn", report.getOverviewEn());
		data.put("aiUsed", report.isAiUsed());
		data.put("aiMessage", report.getAiMessage());
		data.put("regions", report.getRegions().stream().map(r -> Map.of("sidoCode", r.getSidoCode(), "region", r.getRegion(),
				"articleCount", r.getArticleCount(), "summary", r.getSummary(), "keywords", r.getKeywordList())).toList());
		data.put("articles", report.getItems().stream().map(n -> {
			Map<String, Object> a = new LinkedHashMap<>();
			a.put("newsId", n.getNewsId());
			a.put("region", n.getRegion());
			a.put("publishDate", n.getPublishDate() == null ? "" : n.getPublishDate().toString());
			a.put("title", n.getTitle());
			a.put("summary", n.getSummary());
			a.put("oneLine", n.getOneLine());
			a.put("source", n.getSource());
			a.put("url", n.getUrl());
			return a;
		}).toList());
		String name = fileName(report, "json");
		Files.writeString(dir.resolve(name), JsonUtil.MAPPER.writerWithDefaultPrettyPrinter().writeValueAsString(data));
		return name;
	}

	private static InputStream font(String file) {
		InputStream in = NewsReportPdfRenderer.class.getResourceAsStream("/fonts/" + file);
		if (in == null) throw new IllegalStateException("글꼴 파일이 없습니다: fonts/" + file);
		return in;
	}

	// ------------------------------------------------------------------ HTML

	static String html(NewsReport r, LocalDateTime generatedAt) {
		StringBuilder h = new StringBuilder(16_000);
		h.append("<!DOCTYPE html><html lang=\"ko\"><head><meta charset=\"UTF-8\"/><title>")
				.append(esc("EnjoyTrip 여행 뉴스 데일리 리포트 " + r.getReportDate())).append("</title><style>").append(CSS)
				.append("</style></head><body>");

		// 머리말
		h.append("<div class=\"brand\">EnjoyTrip · Daily Travel News Report</div>");
		h.append("<h1>").append(esc(r.getHeadline())).append("</h1>");
		h.append("<div class=\"meta\">기준일 ").append(r.getReportDate()).append(" · 생성 ").append(generatedAt.format(DATE_TIME))
				.append(" · 수집처 ").append(esc(r.getSourceName().isEmpty() ? "-" : r.getSourceName())).append("</div>");

		// 숫자 요약
		h.append("<table class=\"kpi\"><tr>");
		kpi(h, String.valueOf(r.getArticleCount()), "담은 기사");
		kpi(h, String.valueOf(r.getRegions().size()), "지역");
		kpi(h, String.valueOf(r.getInsertedCount()), "이번에 새로 수집");
		kpi(h, r.isAiUsed() ? "AI" : "규칙", "요약 방식");
		h.append("</tr></table>");

		// 전체 요약 + 영어 번역
		h.append("<h2>오늘의 요약</h2><p class=\"overview\">").append(esc(r.getOverview())).append("</p>");
		if (!r.getOverviewEn().isBlank()) {
			h.append("<div class=\"en\"><div class=\"en-label\">English summary (AI translation)</div>")
					.append(esc(r.getOverviewEn())).append("</div>");
		}

		// 지역별 기사 수 막대그래프 (CSS 막대)
		if (!r.getRegions().isEmpty()) {
			int max = r.getRegions().stream().mapToInt(NewsReportRegion::getArticleCount).max().orElse(1);
			h.append("<h2>지역별 기사 수</h2><table class=\"chart\">");
			for (NewsReportRegion region : r.getRegions()) {
				int width = Math.max(4, Math.round(100f * region.getArticleCount() / Math.max(1, max)));
				h.append("<tr><td class=\"chart-label\">").append(esc(region.getRegion()))
						.append("</td><td class=\"chart-track\"><div class=\"bar\" style=\"width:").append(width)
						.append("%\"></div></td><td class=\"chart-value\">").append(region.getArticleCount()).append("건</td></tr>");
			}
			h.append("</table>");
		}

		// 지역별 요약 + 기사 표
		Map<String, List<NewsReportItem>> itemsByRegion = r.getItems().stream()
				.collect(Collectors.groupingBy(NewsReportItem::getSidoCode, LinkedHashMap::new, Collectors.toList()));
		for (NewsReportRegion region : r.getRegions()) {
			h.append("<div class=\"region\"><h3>").append(esc(region.getRegion())).append(" <span class=\"count\">")
					.append(region.getArticleCount()).append("건</span></h3>");
			h.append("<p>").append(esc(region.getSummary())).append("</p>");
			if (!region.getKeywordList().isEmpty()) {
				h.append("<div class=\"chips\">");
				region.getKeywordList().forEach(k -> h.append("<span class=\"chip\">#").append(esc(k)).append("</span> "));
				h.append("</div>");
			}
			h.append("<table class=\"articles\"><thead><tr><th class=\"c-date\">발행일</th><th>기사</th><th class=\"c-src\">언론사</th></tr></thead><tbody>");
			for (NewsReportItem n : itemsByRegion.getOrDefault(region.getSidoCode(), List.of())) {
				h.append("<tr><td class=\"c-date\">").append(n.getPublishDate() == null ? "-" : n.getPublishDate().toString().substring(5))
						.append("</td><td><a href=\"").append(esc(n.getUrl())).append("\">").append(esc(n.getTitle())).append("</a>");
				if (!n.getOneLine().isBlank() && !n.getOneLine().equals(n.getTitle())) {
					h.append("<div class=\"one-line\">").append(esc(n.getOneLine())).append("</div>");
				}
				h.append("</td><td class=\"c-src\">").append(esc(n.getSource())).append("</td></tr>");
			}
			h.append("</tbody></table></div>");
		}
		if (r.getItems().isEmpty()) h.append("<p class=\"empty\">기준일까지 발행된 여행 기사가 없습니다.</p>");

		// 출처 · 고지
		h.append("<div class=\"notice\">기사 출처: ").append(esc(r.getSourceName().isEmpty() ? "저장된 기사" : r.getSourceName()))
				.append(". 제목을 누르면 원문으로 이동합니다. ");
		h.append(r.isAiUsed() ? "요약과 번역은 생성형 AI 가 기사 제목·요약문만 보고 쓴 것이라 원문과 다를 수 있습니다."
				: "이번 리포트는 AI 없이 기사 제목과 자주 나온 낱말로 요약했습니다.");
		if (!r.getAiMessage().isBlank()) h.append(" (").append(esc(r.getAiMessage())).append(")");
		if (!r.getCollectMessage().isBlank()) h.append(" 수집 메모: ").append(esc(r.getCollectMessage()));
		h.append("</div></body></html>");
		return h.toString();
	}

	private static void kpi(StringBuilder h, String value, String label) {
		h.append("<td><div class=\"kpi-value\">").append(esc(value)).append("</div><div class=\"kpi-label\">").append(esc(label))
				.append("</div></td>");
	}

	static String esc(String s) {
		if (s == null) return "";
		return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}

	private static final String CSS = """
			@page { size: A4; margin: 16mm 15mm 18mm 15mm;
			  @bottom-center { content: "EnjoyTrip 여행 뉴스 데일리 리포트  ·  " counter(page) " / " counter(pages);
			    font-family: 'NanumGothic'; font-size: 7.5pt; color: #8a94a6; } }
			body { font-family: 'NanumGothic'; font-size: 9.5pt; line-height: 1.55; color: #1f2933; }
			a { color: #1f2933; text-decoration: none; }
			.brand { font-size: 8pt; font-weight: 700; color: #2f6fed; letter-spacing: 0.5pt; }
			h1 { font-size: 18pt; margin: 4pt 0 2pt 0; line-height: 1.3; }
			.meta { font-size: 8pt; color: #6b7280; padding-bottom: 8pt; border-bottom: 1.5pt solid #2f6fed; }
			h2 { font-size: 11.5pt; margin: 14pt 0 5pt 0; color: #111827; }
			h3 { font-size: 11pt; margin: 0 0 3pt 0; }
			.count { font-size: 8.5pt; color: #6b7280; font-weight: 400; }
			.kpi { width: 100%; border-collapse: separate; border-spacing: 5pt 0; margin: 10pt -5pt 0 -5pt; }
			.kpi td { background: #f1f5fd; border-radius: 4pt; padding: 7pt 9pt; width: 25%; }
			.kpi-value { font-size: 15pt; font-weight: 700; color: #2f6fed; }
			.kpi-label { font-size: 7.5pt; color: #6b7280; }
			.overview { margin: 0; }
			.en { margin-top: 6pt; padding: 6pt 9pt; background: #f8fafc; border-left: 2.5pt solid #9db7f5; font-size: 8.5pt; color: #374151; }
			.en-label { font-size: 7pt; font-weight: 700; color: #6b7280; }
			.chart { width: 100%; border-collapse: collapse; }
			.chart td { padding: 2pt 0; }
			.chart-label { width: 16%; font-size: 8.5pt; }
			.chart-track { width: 74%; }
			.bar { height: 9pt; background: #2f6fed; border-radius: 2pt; }
			.chart-value { width: 10%; text-align: right; font-size: 8.5pt; color: #374151; }
			.region { margin-top: 13pt; page-break-inside: auto; }
			.region p { margin: 0 0 4pt 0; }
			.chips { margin-bottom: 5pt; }
			.chip { display: inline-block; font-size: 7.5pt; color: #2f6fed; background: #eaf1ff; border-radius: 6pt; padding: 1pt 5pt; }
			.articles { width: 100%; border-collapse: collapse; font-size: 8.5pt; }
			.articles th { text-align: left; font-size: 7.5pt; color: #6b7280; font-weight: 700; border-bottom: 1pt solid #d1d5db; padding: 3pt 4pt; }
			.articles td { border-bottom: 0.5pt solid #e5e7eb; padding: 4pt 4pt; vertical-align: top; word-wrap: break-word; }
			.articles tr { page-break-inside: avoid; }
			.c-date { width: 11%; color: #6b7280; }
			.c-src { width: 17%; color: #6b7280; font-size: 7.5pt; }
			.one-line { color: #4b5563; font-size: 8pt; margin-top: 1pt; }
			.empty { color: #6b7280; }
			.notice { margin-top: 16pt; padding-top: 6pt; border-top: 0.5pt solid #d1d5db; font-size: 7.5pt; color: #6b7280; }
			""";
}
