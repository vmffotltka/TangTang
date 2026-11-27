package com.ssafy.enjoytrip.config;

import java.time.Duration;

import org.springframework.context.annotation.Configuration;
import org.springframework.http.CacheControl;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;
import org.springframework.web.servlet.mvc.WebContentInterceptor;

import com.ssafy.enjoytrip.interceptor.LoginInterceptor;
import com.ssafy.enjoytrip.model.service.HotplaceService;
import com.ssafy.enjoytrip.model.service.HotplaceStorage;

import lombok.RequiredArgsConstructor;

@Configuration
@RequiredArgsConstructor
public class MvcConfigurer implements WebMvcConfigurer {

	private final LoginInterceptor loginInterceptor;
	private final HotplaceStorage hotplaceStorage;

	@Override
	public void addInterceptors(InterceptorRegistry registry) {
		// 로그인이 필요한 화면 · API
		registry.addInterceptor(loginInterceptor)
				.addPathPatterns("/member/mypage", "/member/modify", "/member/delete")
				.addPathPatterns("/api/plans/**");

		// API 응답은 브라우저가 캐시하지 않도록 (로그인 상태에 따라 내용이 달라짐)
		WebContentInterceptor noStore = new WebContentInterceptor();
		noStore.setCacheControl(CacheControl.noStore());
		registry.addInterceptor(noStore).addPathPatterns("/api/**");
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
