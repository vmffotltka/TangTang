package com.ssafy.enjoytrip.config;

import java.util.List;

import org.apache.tomcat.util.descriptor.web.JspConfigDescriptorImpl;
import org.apache.tomcat.util.descriptor.web.JspPropertyGroup;
import org.apache.tomcat.util.descriptor.web.JspPropertyGroupDescriptorImpl;
import org.springframework.boot.autoconfigure.condition.ConditionalOnClass;
import org.springframework.boot.tomcat.servlet.TomcatServletWebServerFactory;
import org.springframework.boot.web.server.WebServerFactoryCustomizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * 내장 Tomcat 은 WEB-INF/web.xml 을 읽지 않으므로 web.xml 의 jsp-property-group 을 같은 값으로 등록합니다.
 * (모든 *.jsp, *.jspf 를 UTF-8 로 읽기 - 없으면 pageEncoding 을 선언하지 않은 include 조각의 한글이 깨짐)
 * 외장 Tomcat 에 war 로 배포하면 web.xml 이 적용되고, 이 설정은 내장 Tomcat 클래스가 없어 건너뜁니다.
 */
@Configuration
@ConditionalOnClass(name = "org.springframework.boot.tomcat.servlet.TomcatServletWebServerFactory")
public class EmbeddedTomcatConfig {

	@Bean
	WebServerFactoryCustomizer<TomcatServletWebServerFactory> jspPropertyGroup() {
		return factory -> factory.addContextCustomizers(context -> {
			JspPropertyGroup group = new JspPropertyGroup();
			group.addUrlPattern("*.jsp");
			group.addUrlPattern("*.jspf");
			group.setPageEncoding("UTF-8");
			group.setTrimWhitespace("true");
			context.setJspConfigDescriptor(
					new JspConfigDescriptorImpl(List.of(new JspPropertyGroupDescriptorImpl(group)), List.of()));
		});
	}
}
