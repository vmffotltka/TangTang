package com.ssafy.court.controller;

import java.util.Map;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.Login;
import com.ssafy.court.service.CaseAccessService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/access")
@RequiredArgsConstructor
public class CaseAccessController {
    private final CaseAccessService access;
    public record CreateRequest(@NotBlank @Size(max=40) String title, @NotBlank String category,
            @NotBlank @Size(max=200) String summary, @Size(max=20) String relation, @NotNull @Pattern(regexp="[0-9]{4}", message="비밀번호는 숫자 4자리입니다.") String pin) {}
    public record JoinRequest(@NotNull @Pattern(regexp="[0-9]{4}", message="비밀번호는 숫자 4자리입니다.") String pin) {}
    public record LoginRequest(@NotNull @Pattern(regexp="[0-9]{10}|[0-9]{4}가소[0-9]{1,14}", message="재판 번호 또는 개인 입장번호 10자리를 입력하세요.") String entryNumber,
            @NotNull @Pattern(regexp="[0-9]{4}", message="비밀번호는 숫자 4자리입니다.") String pin) {}

    @PostMapping("/cases") @ResponseStatus(HttpStatus.CREATED)
    public Map<String, Object> create(@Valid @RequestBody CreateRequest r) { return access.create(r.title(), r.category(), r.summary(), r.relation(), r.pin()); }
    @PostMapping("/consultations") @ResponseStatus(HttpStatus.CREATED)
    public Map<String, Object> consult(@Valid @RequestBody CreateRequest r) { return access.createConsultation(r.title(), r.category(), r.summary(), r.pin()); }
    @PostMapping("/invites/{code}") @ResponseStatus(HttpStatus.CREATED)
    public Map<String, Object> join(@PathVariable String code, @Valid @RequestBody JoinRequest r) { return access.join(code, r.pin()); }
    @PostMapping("/login")
    public Map<String, Object> login(@Valid @RequestBody LoginRequest r) { return access.login(r.entryNumber(), r.pin()); }
    @GetMapping("/me")
    public Map<String, Object> mine(@Login AuthMember me) { return access.mine(me); }
}
