package com.ssafy.enjoytrip.model.service;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import lombok.extern.slf4j.Slf4j;

/**
 * 핫플 사진 저장 폴더 (config.properties 의 upload.dir, 비워 두면 사용자 홈/enjoytrip-upload)
 * 브라우저에는 MvcConfigurer 의 리소스 핸들러가 /hotplace/image/** 로 보여줍니다.
 */
@Slf4j
@Component
public class HotplaceStorage {

	private final Path dir;

	public HotplaceStorage(@Value("${upload.dir:}") String uploadDir) {
		this.dir = (uploadDir == null || uploadDir.isBlank()
				? Path.of(System.getProperty("user.home"), "enjoytrip-upload")
				: Path.of(uploadDir.trim())).toAbsolutePath();
	}

	public Path getDir() {
		return dir;
	}

	/** 새 파일 이름(UUID.확장자)으로 저장하고 파일 이름 반환 */
	public String save(byte[] data, String extension) {
		String fileName = UUID.randomUUID() + "." + extension;
		try {
			Files.createDirectories(dir);
			Files.write(dir.resolve(fileName), data);
		} catch (IOException e) {
			throw new UncheckedIOException("핫플 사진을 저장하지 못했습니다.", e);
		}
		return fileName;
	}

	public void delete(String fileName) {
		try {
			Files.deleteIfExists(dir.resolve(fileName));
		} catch (IOException e) {
			log.warn("핫플 사진 삭제 실패: {} ({})", fileName, e.getMessage());
		}
	}
}
