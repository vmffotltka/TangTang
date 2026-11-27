package com.ssafy.enjoytrip.aspect;

import java.util.Arrays;

import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Before;
import org.springframework.stereotype.Component;

import lombok.extern.slf4j.Slf4j;

/** DAO(MyBatis 매퍼) 호출 로그 - 어떤 Service 가 어떤 SQL 을 어떤 값으로 부르는지 확인용 */
@Component
@Aspect
@Slf4j
public class LoggingAspect {

	@Before("execution(* com.ssafy.enjoytrip.model.dao.*.*(..))")
	public void logging(JoinPoint jp) {
		log.debug("dao call: {}{}", jp.getSignature().toShortString(), Arrays.toString(jp.getArgs()));
	}
}
