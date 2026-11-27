package com.ssafy.enjoytrip;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.builder.SpringApplicationBuilder;
import org.springframework.boot.web.servlet.support.SpringBootServletInitializer;

/**
 * EnjoyTrip (Web Spring PJT)
 * - 내장 Tomcat: 이 클래스의 main 실행 (IntelliJ · STS, 또는 mvnw spring-boot:run) → http://localhost:8080/enjoytrip/
 * - 외장 Tomcat: war 로 배포하면 SpringBootServletInitializer 가 Spring 을 띄웁니다.
 */
@SpringBootApplication
public class EnjoyTripApplication extends SpringBootServletInitializer {

	public static void main(String[] args) {
		SpringApplication.run(EnjoyTripApplication.class, args);
	}

	@Override
	protected SpringApplicationBuilder configure(SpringApplicationBuilder builder) {
		return builder.sources(EnjoyTripApplication.class);
	}
}
