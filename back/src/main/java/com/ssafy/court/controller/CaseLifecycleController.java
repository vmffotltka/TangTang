package com.ssafy.court.controller;

import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.Login;
import com.ssafy.court.service.CaseLifecycleService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import lombok.RequiredArgsConstructor;

@RestController
@RequiredArgsConstructor
@RequestMapping("/api/cases/{id}")
public class CaseLifecycleController {
	private final CaseLifecycleService service;
	public record Response(@NotNull Boolean accept) {}

	@GetMapping("/lifecycle")
	public Map<String, Object> state(@PathVariable long id, @Login AuthMember me) {
		return service.state(id, me);
	}
	@DeleteMapping
	@ResponseStatus(HttpStatus.NO_CONTENT)
	public void delete(@PathVariable long id, @Login AuthMember me) {
		service.delete(id, me);
	}
	@PostMapping("/consult/complete")
	public Map<String, Object> finishConsultation(@PathVariable long id, @Login AuthMember me) {
		return service.finishConsultation(id, me);
	}
	@PostMapping("/closure-requests")
	public Map<String, Object> request(@PathVariable long id, @Login AuthMember me) {
		return service.request(id, me);
	}
	@PostMapping("/closure-requests/{requestId}/response")
	public Map<String, Object> respond(@PathVariable long id, @PathVariable String requestId,
			@Valid @RequestBody Response response, @Login AuthMember me) {
		return service.respond(id, requestId, response.accept(), me);
	}
	@DeleteMapping("/closure-requests/{requestId}")
	public Map<String, Object> cancel(@PathVariable long id, @PathVariable String requestId, @Login AuthMember me) {
		return service.cancel(id, requestId, me);
	}
}
