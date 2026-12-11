package com.ssafy.court.batch.pdf;

import java.io.IOException;
import java.io.Writer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;

import org.springframework.stereotype.Component;

import com.ssafy.court.batch.domain.NewsSource;
import com.ssafy.court.batch.tasklet.NewsRules;
import com.ssafy.court.common.JsonUtil;

import lombok.RequiredArgsConstructor;

/** 수집한 데이터셋 내보내기 - 제출용 · 재현용 (뉴스 CSV, 판례집 JSON) */
@Component
@RequiredArgsConstructor
public class DatasetExporter {

	private static final DateTimeFormatter FILE = DateTimeFormatter.ofPattern("yyyyMMdd");

	private final BatchOutput output;

	/** 엑셀에서 바로 열리도록 UTF-8 BOM 을 붙인 CSV. 기사 본문은 저작권을 고려해 바이라인을 지운 200자 발췌와 원문 URL 만 남깁니다. */
	public Path exportNews(LocalDate runDate, List<NewsSource> rows) throws IOException {
		Path file = output.dir().resolve("news-dataset-" + runDate.format(FILE) + ".csv");
		try (Writer w = Files.newBufferedWriter(file, StandardCharsets.UTF_8)) {
			w.write('\uFEFF');
			w.write("news_id,run_date,press,keyword,title,url,published_at,status,reject_reason,debate_score,summary_excerpt\n");
			for (NewsSource n : rows) {
				w.write(String.join(",", String.valueOf(n.getNewsId()), String.valueOf(n.getRunDate()), csv(n.getPress()), csv(n.getKeyword()),
						csv(n.getTitle()), csv(n.getUrl()), csv(n.getPublishedAt() == null ? "" : n.getPublishedAt().toString()), n.getStatus(),
						csv(n.getRejectReason()), n.getDebateScore() == null ? "" : n.getDebateScore().toString(), csv(cut(NewsRules.cleanBody(n.getSummary()), 200))));
				w.write('\n');
			}
		}
		return file;
	}

	/** 법령 근거 자료 CSV - 법령은 저작권법 제7조에 따라 보호받지 않는 저작물이라 본문 전체를 남깁니다. */
	public Path exportLegal(LocalDate runDate, List<com.ssafy.court.domain.LegalDoc> rows) throws IOException {
		Path file = output.dir().resolve("legal-corpus-" + runDate.format(FILE) + ".csv");
		try (Writer w = Files.newBufferedWriter(file, StandardCharsets.UTF_8)) {
			w.write('﻿');
			w.write("doc_id,law_name,ref,title,effective_date,embedding_model,url,content,ai_gloss\n");
			for (var d : rows) {
				w.write(String.join(",", String.valueOf(d.getDocId()), csv(d.getLawName()), csv(d.getRef()), csv(d.getTitle()),
						csv(d.getEffectiveDate()), csv(d.getEmbeddingModel()), csv(d.getUrl()), csv(d.getContent()), csv(d.getGloss())));
				w.write('\n');
			}
		}
		return file;
	}

	public Path exportJson(String name, Object data) throws IOException {
		Path file = output.dir().resolve(name);
		Files.writeString(file, JsonUtil.MAPPER.writerWithDefaultPrettyPrinter().writeValueAsString(data), StandardCharsets.UTF_8);
		return file;
	}

	private static String csv(String s) {
		if (s == null) return "";
		return "\"" + s.replace("\"", "\"\"").replace("\r", " ").replace("\n", " ") + "\"";
	}

	private static String cut(String s, int max) {
		return s == null || s.length() <= max ? s : s.substring(0, max);
	}
}
