package com.ssafy.enjoytrip.controller;

import java.util.List;

import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.ssafy.enjoytrip.model.service.DoodleService;

import lombok.RequiredArgsConstructor;

/**
 * 낙서로 코스 만들기 API (로그인 없이)
 *   POST /api/doodle/course { path: [[위도, 경도], ...], count: 3~8, theme: all|sights|food }
 *        → { length, width, candidates, stops: [{ contentId, title, addr, image, lat, lng, progress, offset, contentTypeId }] }
 */
@RestController
@RequestMapping("/api/doodle")
@RequiredArgsConstructor
public class DoodleRestController {

	private final DoodleService doodleService;

	public record CourseRequest(List<double[]> path, Integer count, String theme) {
	}

	@PostMapping("/course")
	public DoodleService.Course course(@RequestBody CourseRequest request) {
		int count = request.count() == null ? 5 : request.count();
		return doodleService.makeCourse(request.path(), count, DoodleService.Theme.of(request.theme()));
	}
}
