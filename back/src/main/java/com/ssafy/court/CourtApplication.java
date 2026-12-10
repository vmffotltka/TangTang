package com.ssafy.court;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableAsync;

/** 탕탕(사소한 분쟁 재판소) - AI 변호사 · AI 판사 · 배심원 재판 시뮬레이션 커뮤니티 */
@EnableAsync
@SpringBootApplication
public class CourtApplication {

	public static void main(String[] args) {
		SpringApplication.run(CourtApplication.class, args);
	}
}
