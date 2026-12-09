package com.ssafy.court.batch.pdf;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/** 배치 산출물(PDF · 데이터셋) 저장 폴더 - batch.output-dir */
@Component
public class BatchOutput {

	private final Path dir;

	public BatchOutput(@Value("${batch.output-dir:./report-output}") String dir) {
		this.dir = Paths.get(dir).toAbsolutePath().normalize();
	}

	public Path dir() {
		try {
			Files.createDirectories(dir);
		} catch (IOException e) {
			throw new UncheckedIOException(e);
		}
		return dir;
	}

	/** 파일 이름만 받아 폴더 밖으로 나가지 않는 경로를 돌려줍니다 (다운로드 API 용). */
	public Path resolve(String fileName) {
		Path p = dir().resolve(fileName).normalize();
		if (!p.startsWith(dir)) throw new IllegalArgumentException("잘못된 파일 경로입니다.");
		return p;
	}
}
