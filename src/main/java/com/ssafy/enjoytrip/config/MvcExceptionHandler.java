package com.ssafy.enjoytrip.config;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.validation.BindException;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.ServletRequestBindingException;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.servlet.ModelAndView;
import org.springframework.web.servlet.resource.NoResourceFoundException;

import com.ssafy.enjoytrip.exception.ServiceException;

import jakarta.servlet.RequestDispatcher;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.extern.slf4j.Slf4j;

/**
 * 컨트롤러에서 발생한 예외 처리
 * - API(/api/**, 또는 Accept: application/json) → 상태 코드 + { message } (Vue 의 axios 가 message 를 보여줌)
 * - 그 밖의 주소에서 404 → Vue 화면(index.html)으로 넘겨 '페이지를 찾을 수 없음'을 보여줌 (상태 코드는 404 그대로)
 * - 그 밖의 오류 → 상태 코드 + { message }
 */
@Slf4j
@ControllerAdvice
public class MvcExceptionHandler {

	private static final String BAD_REQUEST = "요청 값이 올바르지 않습니다.";

	@ExceptionHandler(ServiceException.class)
	public Object handleService(ServiceException e, HttpServletRequest request, HttpServletResponse response) {
		return fail(request, response, e.getStatus(), e.getMessage());
	}

	@ExceptionHandler({ MissingServletRequestParameterException.class, MethodArgumentTypeMismatchException.class,
			HttpMessageNotReadableException.class, BindException.class })
	public Object handleBadRequest(Exception e, HttpServletRequest request, HttpServletResponse response) {
		log.debug("잘못된 요청 {}: {}", request.getRequestURI(), e.getMessage());
		return fail(request, response, 400, BAD_REQUEST);
	}

	/** @RequestAttribute(loginUser) 가 없을 때 등 (보통은 JwtAuthInterceptor 가 먼저 막음) */
	@ExceptionHandler(ServletRequestBindingException.class)
	public Object handleBinding(ServletRequestBindingException e, HttpServletRequest request, HttpServletResponse response) {
		return fail(request, response, 401, "로그인이 필요합니다.");
	}

	/** spring.servlet.multipart.max-file-size 초과 (핫플 사진) */
	@ExceptionHandler(MaxUploadSizeExceededException.class)
	public Object handleUploadSize(HttpServletRequest request, HttpServletResponse response) {
		return fail(request, response, 400, "사진은 5MB 이하만 올릴 수 있습니다.");
	}

	@ExceptionHandler(NoResourceFoundException.class)
	public Object handleNotFound(HttpServletRequest request, HttpServletResponse response) {
		return fail(request, response, 404, "요청한 페이지를 찾을 수 없습니다.");
	}

	@ExceptionHandler(HttpRequestMethodNotSupportedException.class)
	public Object handleMethod(HttpServletRequest request, HttpServletResponse response) {
		return fail(request, response, 405, "지원하지 않는 요청 방식입니다.");
	}

	@ExceptionHandler(Exception.class)
	public Object handle500(Exception e, HttpServletRequest request, HttpServletResponse response) {
		// Tomcat 은 UTF-8 로 해석할 수 없는 요청 파라미터를 예외로 알림 (InvalidParameterException)
		if (e.getClass().getName().endsWith("InvalidParameterException")) {
			return fail(request, response, 400, "요청 값을 읽을 수 없습니다. UTF-8 로 보내주세요.");
		}
		log.error("요청 처리 중 오류: {}", request.getRequestURI(), e);
		return fail(request, response, 500, "요청을 처리하지 못했습니다. 잠시 후 다시 시도해주세요.");
	}

	private static Object fail(HttpServletRequest request, HttpServletResponse response, int status, String message) {
		if (status == 404 && !wantsJson(request) && request.getAttribute(RequestDispatcher.FORWARD_REQUEST_URI) == null) {
			// 이미 index.html 로 넘긴 요청이 다시 404 면 (Vue 를 빌드하지 않음) 무한 반복하지 않도록 아래 JSON 으로
			ModelAndView mav = new ModelAndView("forward:/index.html");
			mav.setStatus(HttpStatus.NOT_FOUND);
			return mav;
		}
		return ResponseEntity.status(status).body(Map.of("message", message));
	}

	private static boolean wantsJson(HttpServletRequest request) {
		if (request.getRequestURI().startsWith(request.getContextPath() + "/api/")) return true;
		String accept = request.getHeader("Accept");
		return accept != null && accept.contains("application/json");
	}
}
