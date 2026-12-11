package com.ssafy.court.config;

import org.springdoc.core.utils.SpringDocUtils;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import com.ssafy.court.auth.AuthMember;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;

/**
 * REST API 명세 (명세서 1.3 작업 순서 10) - 서버 실행 후 http://localhost:8080/swagger-ui.html
 * 로그인 API 로 받은 accessToken 을 오른쪽 위 Authorize 에 넣으면 인증이 필요한 API 도 시험할 수 있습니다.
 */
@Configuration
public class OpenApiConfig {

	static {
		// @Login AuthMember 는 JWT 에서 꺼내는 값이라 요청 파라미터로 보이지 않게 합니다.
		SpringDocUtils.getConfig().addRequestWrapperToIgnore(AuthMember.class);
	}

	@Bean
	public OpenAPI courtOpenApi() {
		String scheme = "bearer-jwt";
		return new OpenAPI()
				.info(new Info().title("탕탕 · 사소한 분쟁 재판소 API").version("1.0")
						.description("사건 접수 · AI 변호사 상담(SSE) · 진술서 · 변론 · 배심원 투표 · AI 판결 · 커뮤니티 · 관리자 · Spring Batch"))
				.components(new Components().addSecuritySchemes(scheme,
						new SecurityScheme().type(SecurityScheme.Type.HTTP).scheme("bearer").bearerFormat("JWT")))
				.addSecurityItem(new SecurityRequirement().addList(scheme));
	}
}
