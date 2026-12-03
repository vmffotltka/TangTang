package com.ssafy.enjoytrip.config;

import java.time.Duration;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.CacheControl;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;
import org.springframework.web.servlet.mvc.WebContentInterceptor;

import com.ssafy.enjoytrip.interceptor.JwtAuthInterceptor;
import com.ssafy.enjoytrip.interceptor.LoginInterceptor;
import com.ssafy.enjoytrip.model.service.HotplaceService;
import com.ssafy.enjoytrip.model.service.HotplaceStorage;

import lombok.RequiredArgsConstructor;

@Configuration
@RequiredArgsConstructor
public class MvcConfigurer implements WebMvcConfigurer {

	private final JwtAuthInterceptor jwtAuthInterceptor;
	private final LoginInterceptor loginInterceptor;
	private final HotplaceStorage hotplaceStorage;

	@Value("${app.cors.allowed-origins:http://localhost:5173}")
	private String[] allowedOrigins;

	@Override
	public void addInterceptors(InterceptorRegistry registry) {
		// 1) Access Token(JWT) → 요청 속성의 로그인 회원 (토큰이 없으면 비로그인)
		registry.addInterceptor(jwtAuthInterceptor).addPathPatterns("/api/**").order(0);

		// 2) 로그인이 필요한 API (게시판 · 핫플처럼 글쓰기만 로그인이 필요한 곳은 서비스가 확인)
		registry.addInterceptor(loginInterceptor)
				.addPathPatterns("/api/members/me", "/api/plans/**")
				.order(1);

		// API 응답은 브라우저가 캐시하지 않도록 (로그인 상태에 따라 내용이 달라짐)
		WebContentInterceptor noStore = new WebContentInterceptor();
		noStore.setCacheControl(CacheControl.noStore());
		registry.addInterceptor(noStore).addPathPatterns("/api/**");
	}

	/** Vue 개발 서버에서 직접 호출할 때 (Refresh Token 쿠키를 위해 allowCredentials) */
	@Override
	public void addCorsMappings(CorsRegistry registry) {
		registry.addMapping("/api/**")
				.allowedOrigins(allowedOrigins)
				.allowedMethods("GET", "POST", "PUT", "DELETE", "PATCH", "OPTIONS")
				.allowCredentials(true)
				.maxAge(3600);
	}

	/** 가상 경로 /hotplace/image/** → 업로드 폴더 (파일 이름은 UUID, ../ 같은 경로 조작은 Spring 이 차단) */
	@Override
	public void addResourceHandlers(ResourceHandlerRegistry registry) {
		String location = hotplaceStorage.getDir().toUri().toString();
		registry.addResourceHandler(HotplaceService.IMAGE_PATH + "**")
				.addResourceLocations(location.endsWith("/") ? location : location + "/")
				.setCacheControl(CacheControl.maxAge(Duration.ofDays(1)).cachePublic());
	}
}
