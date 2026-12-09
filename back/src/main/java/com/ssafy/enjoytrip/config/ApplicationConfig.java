package com.ssafy.enjoytrip.config;

import org.apache.ibatis.annotations.Mapper;
import org.mybatis.spring.annotation.MapperScan;
import org.springframework.context.annotation.Configuration;

/** model.dao · batch.dao 의 @Mapper 인터페이스를 MyBatis 매퍼 빈으로 등록 (SQL 은 resources/mappers/*.xml) */
@Configuration
@MapperScan(basePackages = { "com.ssafy.enjoytrip.model.dao", "com.ssafy.enjoytrip.batch.dao" }, annotationClass = Mapper.class)
public class ApplicationConfig {
}
