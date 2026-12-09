package com.ssafy.enjoytrip.external;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Map;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import com.ssafy.enjoytrip.exception.ServiceException;

/**
 * 공공데이터포털(apis.data.go.kr) 호출 공통
 * 인증키는 서버 설정(config.properties 의 data.go.kr.service-key)에만 두고, 브라우저에는 내려보내지 않습니다.
 */
@Component
public class PublicDataClient {

	public static final HttpClient HTTP = HttpClient.newBuilder()
			.connectTimeout(Duration.ofSeconds(5))
			.followRedirects(HttpClient.Redirect.NORMAL)
			.build();

	private final String serviceKey;

	public PublicDataClient(@Value("${data.go.kr.service-key:}") String serviceKey) {
		this.serviceKey = serviceKey == null ? "" : serviceKey.trim();
	}

	public boolean hasKey() {
		return !serviceKey.isEmpty();
	}

	/** 응답 본문 (상태 코드, Content-Type 포함) */
	public record Response(int status, String contentType, String body) {
	}

	public Response get(String baseUrl, String operation, Map<String, String> params) {
		String key = serviceKey;
		if (key.isBlank()) {
			throw new ServiceException(503, "공공데이터포털 인증키가 설정되지 않았습니다. 서버의 config.properties 를 확인하세요.");
		}
		// 포털의 Decoding 키는 URL 인코딩해서 보내고, 이미 인코딩된(Encoding) 키는 그대로 보냅니다.
		String encodedKey = key.contains("%") ? key : encode(key);
		String query = params.entrySet().stream()
				.filter(e -> e.getValue() != null && !e.getValue().isBlank())
				.map(e -> encode(e.getKey()) + "=" + encode(e.getValue()))
				.collect(Collectors.joining("&"));
		String url = baseUrl + "/" + operation + "?serviceKey=" + encodedKey + (query.isEmpty() ? "" : "&" + query);
		return send(url, Map.of());
	}

	public static Response send(String url, Map<String, String> headers) {
		HttpRequest.Builder builder = HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(15)).GET();
		headers.forEach(builder::header);
		try {
			HttpResponse<String> res = HTTP.send(builder.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
			return new Response(res.statusCode(), res.headers().firstValue("Content-Type").orElse("text/plain"), res.body());
		} catch (IOException e) {
			throw new ServiceException(502, "외부 API 에 연결하지 못했습니다. 잠시 후 다시 시도해주세요.", e);
		} catch (InterruptedException e) {
			Thread.currentThread().interrupt();
			throw new ServiceException(503, "요청이 중단되었습니다.", e);
		}
	}

	public static String encode(String value) {
		return URLEncoder.encode(value, StandardCharsets.UTF_8);
	}
}
