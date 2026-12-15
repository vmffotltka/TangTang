package com.ssafy.court.batch.pdf;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.temporal.IsoFields;
import java.util.List;

import org.jsoup.Jsoup;
import org.jsoup.helper.W3CDom;
import org.springframework.stereotype.Component;

import com.fasterxml.jackson.databind.JsonNode;
import com.openhtmltopdf.outputdevice.helper.BaseRendererBuilder.FontStyle;
import com.openhtmltopdf.pdfboxout.PdfRendererBuilder;
import com.ssafy.court.batch.ai.WeeklyReportWriter;
import com.ssafy.court.batch.domain.WeeklyCase;
import com.ssafy.court.common.JsonUtil;

import lombok.RequiredArgsConstructor;

/**
 * 주간 판례집 PDF (F904) - HTML 템플릿(법률 문서 양식)을 Openhtmltopdf 로 PDF 변환합니다.
 * 문서 구조(표지 → 이번 주 민심 → 사건 일람표 → 사건별 판결문)는 생성형 AI 로 초안을 받아 다듬었습니다.
 * 한글은 나눔고딕(SIL OFL)을 PDF 에 내장합니다.
 */
@Component
@RequiredArgsConstructor
public class WeeklyReportPdfRenderer {

	private static final String FONT = "NanumGothic";
	private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("yyyy. M. d.");
	private static final DateTimeFormatter FILE = DateTimeFormatter.ofPattern("yyyyMMdd");

	private final BatchOutput output;

	public static String fileName(LocalDate weekStart) {
		return "weekly-precedents-" + weekStart.format(FILE) + ".pdf";
	}

	/** PDF 를 쓰고 경로를 돌려줍니다. 임시 파일에 다 쓴 뒤 이름을 바꿔, 쓰다 만 파일이 내려받아지지 않게 합니다. */
	public Path render(LocalDate weekStart, List<WeeklyCase> cases, String overview, boolean aiUsed) throws IOException {
		Path dir = output.dir();
		Path target = dir.resolve(fileName(weekStart));
		Path temp = Files.createTempFile(dir, "rendering-", ".pdf");
		try (OutputStream out = Files.newOutputStream(temp)) {
			PdfRendererBuilder builder = new PdfRendererBuilder();
			builder.useFastMode();
			builder.useFont(() -> font("NanumGothic-Regular.ttf"), FONT, 400, FontStyle.NORMAL, true);
			builder.useFont(() -> font("NanumGothic-Bold.ttf"), FONT, 700, FontStyle.NORMAL, true);
			builder.withW3cDocument(new W3CDom().fromJsoup(Jsoup.parse(html(weekStart, cases, overview, aiUsed))), "/");
			builder.toStream(out);
			builder.run();
		} catch (IOException | RuntimeException e) {
			Files.deleteIfExists(temp);
			throw e;
		}
		Files.move(temp, target, StandardCopyOption.REPLACE_EXISTING);
		return target;
	}

	String html(LocalDate weekStart, List<WeeklyCase> cases, String overview, boolean aiUsed) {
		int issueNo = weekStart.get(IsoFields.WEEK_OF_WEEK_BASED_YEAR);
		StringBuilder h = new StringBuilder();
		h.append("<html><head><meta charset='UTF-8'/><style>").append(CSS).append("</style></head><body>");
		// 표지
		h.append("<div class='cover'><div class='seal'>판</div><p class='org'>탕탕 · 사소한 분쟁 재판소</p>")
				.append("<h1>주간 판례집</h1><p class='issue'>").append(weekStart.getYear()).append("년 제").append(issueNo).append("호</p>")
				.append("<p class='period'>선고 기간 ").append(weekStart.format(DATE)).append(" ~ ").append(weekStart.plusDays(6).format(DATE)).append("</p>")
				.append("<p class='meta'>수록 사건 ").append(cases.size()).append("건 · 발행 ").append(LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy. M. d. HH:mm")))
				.append(aiUsed ? " · 요지 작성: 생성형 AI" : " · 요지 작성: 규칙 기반(AI 미사용)").append("</p></div>");
		// 이번 주 민심
		h.append("<h2>이번 주 민심</h2><div class='overview'>").append(esc(overview)).append("</div>");
		// 일람표
		if (!cases.isEmpty()) {
			h.append("<h2>사건 일람표</h2><table class='index'><thead><tr><th>사건번호</th><th>사건명</th><th>분야</th><th>AI 판결</th><th>배심원 다수</th><th>일치</th></tr></thead><tbody>");
			for (WeeklyCase c : cases) {
				h.append("<tr><td>").append(esc(c.getCaseNo())).append("</td><td>").append(esc(c.getTitle())).append("</td><td>").append(esc(c.getCategory()))
						.append("</td><td>").append(WeeklyReportWriter.rulingLabel(c.getRuling())).append("</td><td>").append(WeeklyReportWriter.rulingLabel(c.getJuryResult()))
						.append("</td><td class='").append(Boolean.FALSE.equals(c.getIsMatched()) ? "diff'>엇갈림" : "same'>일치").append("</td></tr>");
			}
			h.append("</tbody></table>");
		}
		// 사건별 판결문
		int no = 1;
		for (WeeklyCase c : cases) {
			h.append("<div class='case'><p class='caseno'>").append(no++).append(". ").append(esc(c.getCaseNo())).append(" · ").append(esc(c.getCategory())).append("</p>")
					.append("<h3>").append(esc(c.getTitle())).append("</h3>");
			if (Boolean.FALSE.equals(c.getIsMatched())) h.append("<p class='tag'>민심과 법리가 엇갈린 사건</p>");
			h.append("<p class='summary'>").append(esc(c.getSummary())).append("</p>");
			h.append("<p class='label'>주 문</p><div class='order'>").append(esc(c.getOrderText())).append("</div>");
			h.append("<p class='label'>이 유</p><ol class='reasons'>");
			for (JsonNode r : safeTree(c.getReason())) {
				h.append("<li><b>").append(esc(r.path("issue").asText())).append("</b><br/>").append(esc(r.path("judgment").asText())).append("</li>");
			}
			h.append("</ol><p class='label'>탕탕 미션</p><p class='penalty'>").append(esc(noEmoji(c.getPenalty()))).append("</p>");
			h.append("<p class='label'>배심원 평결</p>").append(juryBar(c));
			h.append("<p class='label'>판결 요지</p><p class='gist'>").append(esc(c.getGist())).append("</p>");
			List<String> cited = JsonUtil.readStrings(c.getCitedPrecedents());
			if (!cited.isEmpty()) h.append("<p class='cited'>인용 판례: ").append(esc(String.join(", ", cited))).append("</p>");
			h.append("</div>");
		}
		h.append("<p class='footer-note'>이 판례집은 탕탕(사소한 분쟁 재판소)의 시뮬레이션 판결을 모은 것으로 법적 효력이 없습니다. 당사자는 원고 · 피고로만 표시합니다.</p>");
		h.append("</body></html>");
		return h.toString();
	}

	private static String juryBar(WeeklyCase c) {
		int total = Math.max(1, c.getJuryP() + c.getJuryD() + c.getJurySettle());
		StringBuilder b = new StringBuilder("<table class='jury'><tr>");
		appendBar(b, "원고 승", c.getJuryP(), total, "p");
		appendBar(b, "피고 승", c.getJuryD(), total, "d");
		appendBar(b, "화해 권고", c.getJurySettle(), total, "s");
		return b.append("</tr></table>").toString();
	}

	private static void appendBar(StringBuilder b, String label, int count, int total, String cls) {
		int pct = Math.round(count * 100f / total);
		b.append("<td class='bar-cell'><div class='bar-label'>").append(label).append(" ").append(count).append("명 (").append(pct).append("%)</div>")
				.append("<div class='bar-bg'><div class='bar ").append(cls).append("' style='width:").append(Math.max(pct, 1)).append("%'></div></div></td>");
	}

	private static Iterable<JsonNode> safeTree(String json) {
		try {
			return JsonUtil.tree(json);
		} catch (IllegalArgumentException e) {
			return List.of();
		}
	}

	private static InputStream font(String file) {
		InputStream in = WeeklyReportPdfRenderer.class.getResourceAsStream("/fonts/" + file);
		if (in == null) throw new IllegalStateException("폰트가 없습니다: " + file);
		return in;
	}

	/** PDF 글꼴(Pretendard)에는 이모지가 없어 빈 네모로 찍히므로, 탕탕 미션의 이모지는 PDF 에서만 뺍니다. */
	static String noEmoji(String s) {
		return s == null ? null : s.replaceAll("[\\x{1F000}-\\x{1FAFF}\\x{2600}-\\x{27BF}\\x{2B00}-\\x{2BFF}\\x{FE0F}\\x{200D}]", "").replaceAll("\\s{2,}", " ").strip();
	}

	static String esc(String s) {
		if (s == null) return "";
		return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("\n", "<br/>");
	}

	private static final String CSS = """
			@page { size: A4; margin: 22mm 18mm 20mm 18mm;
			  @top-right { content: "탕탕 · 주간 판례집"; font-family: NanumGothic; font-size: 8pt; color: #8a7f72; }
			  @bottom-center { content: "- " counter(page) " -"; font-family: NanumGothic; font-size: 9pt; color: #555; } }
			body { font-family: NanumGothic; font-size: 10.5pt; line-height: 1.6; color: #222; }
			.cover { text-align: center; border: 3px double #5b3a1e; padding: 26mm 10mm 18mm; margin-bottom: 10mm; page-break-after: always; }
			.seal { display: inline-block; width: 22mm; height: 22mm; line-height: 22mm; border-radius: 11mm; border: 2px solid #a8322d; color: #a8322d; font-size: 26pt; font-weight: 700; }
			.org { margin-top: 8mm; letter-spacing: 6px; color: #5b3a1e; font-weight: 700; }
			h1 { font-size: 30pt; margin: 4mm 0; letter-spacing: 10px; color: #2b1d12; }
			.issue { font-size: 13pt; font-weight: 700; } .period { margin-top: 10mm; } .meta { font-size: 9pt; color: #666; }
			h2 { font-size: 14pt; color: #5b3a1e; border-bottom: 2px solid #5b3a1e; padding-bottom: 2mm; margin-top: 8mm; }
			.overview { background: #faf6ef; border-left: 4px solid #a8322d; padding: 4mm 5mm; }
			table.index { width: 100%; border-collapse: collapse; font-size: 9pt; }
			table.index th { background: #5b3a1e; color: #fff; padding: 2mm; }
			table.index td { border-bottom: 1px solid #ddd; padding: 2mm; text-align: center; }
			td.diff { color: #a8322d; font-weight: 700; } td.same { color: #2e6b3f; }
			.case { page-break-before: always; }
			.caseno { color: #8a7f72; font-size: 9pt; margin: 0; } h3 { font-size: 16pt; margin: 1mm 0 2mm; }
			.tag { display: inline-block; background: #a8322d; color: #fff; font-size: 8.5pt; padding: 1mm 3mm; margin: 0 0 2mm; }
			.summary { color: #555; font-style: italic; }
			.label { font-weight: 700; color: #5b3a1e; letter-spacing: 4px; margin: 4mm 0 1mm; }
			.order { border: 1.5px solid #2b1d12; padding: 3mm 5mm; font-weight: 700; font-size: 11.5pt; }
			.reasons li { margin-bottom: 2mm; } .penalty { margin: 0; }
			table.jury { width: 100%; border-collapse: collapse; } .bar-cell { width: 33%; padding-right: 3mm; vertical-align: top; }
			.bar-label { font-size: 8.5pt; } .bar-bg { background: #eee; height: 4mm; } .bar { height: 4mm; }
			.bar.p { background: #3b6ea8; } .bar.d { background: #a8322d; } .bar.s { background: #8a7f72; }
			.gist { background: #f6f6f6; padding: 3mm 4mm; } .cited { font-size: 9pt; color: #666; }
			.footer-note { margin-top: 10mm; font-size: 8.5pt; color: #888; text-align: center; }
			""";
}
