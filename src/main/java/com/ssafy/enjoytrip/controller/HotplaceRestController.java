package com.ssafy.enjoytrip.controller;

import java.io.IOException;
import java.util.List;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.WebDataBinder;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.InitBinder;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.multipart.MultipartFile;

import com.ssafy.enjoytrip.auth.AuthConst;
import com.ssafy.enjoytrip.model.dto.HotplaceDto;
import com.ssafy.enjoytrip.model.dto.MemberDto;
import com.ssafy.enjoytrip.model.service.HotplaceService;

import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;

/** 핫플 API (F105) - 목록은 누구나, 등록·삭제는 로그인한 회원 (HotplaceService 가 확인) */
@RestController
@RequestMapping("/api/hotplaces")
@RequiredArgsConstructor
public class HotplaceRestController {

	private final HotplaceService hotplaceService;

	/** 폼에서 받을 값만 바인딩 (writer, imageFile 등은 서버가 채움) */
	@InitBinder("hotplace")
	void allowFormFields(WebDataBinder binder) {
		binder.setAllowedFields("name", "visitDate", "type", "desc", "lat", "lng", "roadAddr", "jibunAddr");
	}

	/** 장소 유형 (등록 폼의 선택지) */
	@GetMapping("/types")
	public List<String> types() {
		return HotplaceService.TYPES;
	}

	@GetMapping
	public List<HotplaceDto> list(HttpServletRequest request) {
		return hotplaceService.listHotplace(request.getContextPath());
	}

	/** 등록 (multipart: photo + 입력값) → 201 */
	@PostMapping
	public ResponseEntity<HotplaceDto> regist(@ModelAttribute("hotplace") HotplaceDto hotplace,
			@RequestParam(required = false) MultipartFile photo,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user,
			HttpServletRequest request) throws IOException {
		hotplace.setWriter(user == null ? null : user.getMemberId());
		byte[] bytes = photo == null ? null : photo.getBytes();
		HotplaceDto saved = hotplaceService.registHotplace(hotplace, bytes, request.getContextPath());
		return ResponseEntity.status(HttpStatus.CREATED).body(saved);
	}

	@DeleteMapping("/{id}")
	public Map<String, Boolean> delete(@PathVariable int id,
			@RequestAttribute(name = AuthConst.LOGIN_USER, required = false) MemberDto user) {
		hotplaceService.deleteHotplace(id, user);
		return Map.of("deleted", true);
	}
}
