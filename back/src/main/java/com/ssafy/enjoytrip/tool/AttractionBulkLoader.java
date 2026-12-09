package com.ssafy.enjoytrip.tool;

import java.util.ArrayList;
import java.util.List;

import org.springframework.boot.WebApplicationType;
import org.springframework.boot.builder.SpringApplicationBuilder;
import org.springframework.context.ConfigurableApplicationContext;

import com.ssafy.enjoytrip.EnjoyTripApplication;
import com.ssafy.enjoytrip.model.dao.RegionDao;
import com.ssafy.enjoytrip.model.dto.RegionDto;
import com.ssafy.enjoytrip.model.service.AttractionService;

/**
 * 전국 관광지 일괄 적재 (심화 - "전국 관광지 정보를 API 요청을 통해 받아 정리")
 *
 * TourAPI 지역기반 관광정보(areaBasedList2)를 시도 단위로 1,000건씩 모두 받아 attraction 테이블에 upsert 하고
 * attraction_collect_log 에 수집 기록을 남깁니다. 웹 서버 없이 Spring 컨테이너만 띄워 같은 Service · 매퍼를 씁니다.
 *
 * 실행 (config.properties 에 DB 접속 정보와 공공데이터 인증키 필요)
 *   mvnw -q compile exec:java -Dexec.mainClass=com.ssafy.enjoytrip.tool.AttractionBulkLoader                         전국 (약 5만 건, API 약 50회)
 *   mvnw -q compile exec:java -Dexec.mainClass=com.ssafy.enjoytrip.tool.AttractionBulkLoader -Dexec.args="26 11/110"  부산 전체 + 서울 종로구만
 */
public final class AttractionBulkLoader {

	private static final int MAX_PAGES = 100; // 시도 하나 최대 10만 건

	private AttractionBulkLoader() {
	}

	public static void main(String[] args) {
		try (ConfigurableApplicationContext ctx = new SpringApplicationBuilder(EnjoyTripApplication.class)
				.web(WebApplicationType.NONE)
				.run("--spring.main.banner-mode=off", "--logging.level.root=warn", "--logging.level.com.ssafy=warn")) {
			run(ctx.getBean(AttractionService.class), ctx.getBean(RegionDao.class), args);
		}
	}

	private static void run(AttractionService service, RegionDao regionDao, String[] args) {
		List<String[]> targets = new ArrayList<>();
		if (args.length == 0 || "--all".equals(args[0])) {
			for (RegionDto sido : regionDao.listSido()) targets.add(new String[] { sido.getCode(), "" });
		} else {
			for (String arg : args) {
				String[] parts = arg.split("/");
				targets.add(new String[] { parts[0], parts.length > 1 ? parts[1] : "" });
			}
		}

		long started = System.currentTimeMillis();
		int totalSaved = 0;
		for (String[] target : targets) {
			String label = target[0] + (target[1].isEmpty() ? "" : "/" + target[1]);
			try {
				AttractionService.CollectResult r = service.collectRegion(target[0], target[1], null, MAX_PAGES);
				totalSaved += r.saved();
				System.out.printf("[%s] TourAPI %,d건 → 저장 %,d건%n", label, r.totalCount(), r.saved());
			} catch (RuntimeException e) {
				System.out.printf("[%s] 실패: %s%n", label, e.getMessage());
			}
		}
		System.out.printf("완료: %,d건 저장 (%.1f초)%n", totalSaved, (System.currentTimeMillis() - started) / 1000.0);
	}
}
