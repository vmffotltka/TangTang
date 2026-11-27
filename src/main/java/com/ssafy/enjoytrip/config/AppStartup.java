package com.ssafy.enjoytrip.config;

import java.sql.Connection;
import java.sql.SQLException;

import javax.sql.DataSource;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.web.context.ServletContextAware;

import com.ssafy.enjoytrip.external.PublicDataClient;
import com.ssafy.enjoytrip.model.service.HotplaceStorage;

import jakarta.servlet.ServletContext;
import lombok.extern.slf4j.Slf4j;

/**
 * 서버 시작 시 설정 (6회차 AppContextListener 대신)
 * - 화면(JSP)에서 쓰는 카카오맵 키를 application 영역에 둡니다. (header.jspf 의 applicationScope.kakaoKey)
 * - DB 연결과 API 키 설정 여부를 로그로 알려줍니다.
 */
@Slf4j
@Component
public class AppStartup implements ServletContextAware, ApplicationRunner {

	private final DataSource dataSource;
	private final PublicDataClient publicData;
	private final HotplaceStorage hotplaceStorage;
	private final String kakaoJsKey;

	public AppStartup(DataSource dataSource, PublicDataClient publicData, HotplaceStorage hotplaceStorage,
			@Value("${kakao.js-key:}") String kakaoJsKey) {
		this.dataSource = dataSource;
		this.publicData = publicData;
		this.hotplaceStorage = hotplaceStorage;
		this.kakaoJsKey = kakaoJsKey == null ? "" : kakaoJsKey.trim();
	}

	/** 웹 서버로 실행할 때만 호출됨 (콘솔 실행 EnjoyTripApp 은 ServletContext 가 없음) */
	@Override
	public void setServletContext(ServletContext servletContext) {
		servletContext.setAttribute("kakaoKey", kakaoJsKey);
	}

	@Override
	public void run(ApplicationArguments args) {
		try (Connection conn = dataSource.getConnection()) {
			log.info("DB 연결 확인: {}", conn.getMetaData().getURL());
		} catch (SQLException e) {
			log.warn("DB 에 연결하지 못했습니다. db/enjoytrip.sql 실행 여부와 config.properties 를 확인하세요. {}", e.getMessage());
		}
		if (!publicData.hasKey()) log.warn("data.go.kr.service-key 가 없어 관광지·날씨·충전소 조회가 동작하지 않습니다.");
		if (kakaoJsKey.isEmpty()) log.warn("kakao.js-key 가 없어 지도가 표시되지 않습니다.");
		log.info("핫플 사진 저장 폴더: {}", hotplaceStorage.getDir());
	}
}
