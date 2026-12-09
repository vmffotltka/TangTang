package com.ssafy.court.auth;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * 컨트롤러 파라미터에 로그인 회원(AuthMember)을 주입합니다.
 * required=true 면 토큰이 없을 때 401, false 면 null 을 주입합니다 (비회원도 볼 수 있는 화면).
 * admin=true 면 관리자가 아닐 때 403.
 */
@Target(ElementType.PARAMETER)
@Retention(RetentionPolicy.RUNTIME)
public @interface Login {
	boolean required() default true;

	boolean admin() default false;
}
