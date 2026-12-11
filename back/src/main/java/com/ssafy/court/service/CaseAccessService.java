package com.ssafy.court.service;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Map;
import java.util.UUID;
import com.ssafy.court.auth.*;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.*;
import com.ssafy.court.domain.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class CaseAccessService {
    private static final SecureRandom RANDOM = new SecureRandom();
    private final CaseAccessDao accessDao;
    private final MemberDao memberDao;
    private final CaseDao caseDao;
    private final CaseService cases;
    private final JwtProvider jwt;
    private final PinHasher hasher;
    private final String dummyHash;

    public CaseAccessService(CaseAccessDao accessDao, MemberDao memberDao, CaseDao caseDao,
            CaseService cases, JwtProvider jwt, PinHasher hasher) {
        this.accessDao = accessDao; this.memberDao = memberDao; this.caseDao = caseDao;
        this.cases = cases; this.jwt = jwt; this.hasher = hasher;
        this.dummyHash = hasher.hash("0000000000", "0000");
    }

    @Transactional
    public Map<String, Object> create(String title, String category, String summary, String relation, String pin) {
        validatePin(pin);
        Member member = guest("원고");
        TrialCase trial = cases.file(identity(member), title, category, summary, relation);
        return issue(member, trial, credential(member, trial, "P", pin));
    }

    @Transactional
    public Map<String, Object> createConsultation(String title, String category, String summary, String pin) {
        validatePin(pin);
        Member member = guest("의뢰인");
        TrialCase consultation = cases.consult(identity(member), title, category, summary);
        return issue(member, consultation, credential(member, consultation, "P", pin));
    }

    @Transactional
    public Map<String, Object> join(String code, String pin) {
        validatePin(pin);
        TrialCase trial = caseDao.findByInviteCode(code);
        if (trial == null) throw ApiException.notFound("초대");
        if (trial.getDefendantId() != null) throw ApiException.conflict("이미 참여가 완료된 초대입니다. 본인의 입장번호로 들어가세요.");
        Member member = guest("피고");
        // The existing conditional UPDATE elects exactly one defendant; all loser inserts roll back.
        trial = cases.accept(code, identity(member));
        return issue(member, trial, credential(member, trial, "D", pin));
    }

    // Authentication failures must commit the failure count and lock. The row lock serializes retries.
    @Transactional(noRollbackFor = ApiException.class)
    public Map<String, Object> login(String number, String pin) {
        validatePin(pin);
        if (number == null || !number.matches("[0-9]{10}")) throw ApiException.badRequest("입장번호 10자리를 입력하세요.");
        CaseAccess access = accessDao.lock(number);
        if (access == null) {
            hasher.matches(number, pin, dummyHash);
            throw invalid();
        }
        LocalDateTime now = LocalDateTime.now();
        if (access.getLockedUntil() != null && access.getLockedUntil().isAfter(now)) throw locked();
        if (access.getLockedUntil() != null) access.setFailedAttempts(0);
        if (!hasher.matches(number, pin, access.getPinHash())) {
            access.setFailedAttempts(access.getFailedAttempts() + 1);
            access.setLockedUntil(access.getFailedAttempts() >= 5 ? now.plusMinutes(5) : null);
            accessDao.updateAttempts(access);
            if (access.getLockedUntil() != null) throw locked();
            throw invalid();
        }
        Member member = memberDao.findById(access.getMemberId());
        TrialCase trial = caseDao.findById(access.getCaseId());
        if (member == null || !"ACTIVE".equals(member.getStatus()) || trial == null || !access.getSide().equals(trial.sideOf(member.getMemberId()))) throw invalid();
        access.setFailedAttempts(0); access.setLockedUntil(null);
        accessDao.updateAttempts(access);
        return issue(member, trial, access);
    }

    public Map<String, Object> mine(AuthMember me) {
        CaseAccess access = accessDao.findByMember(me.memberId());
        return access == null || caseDao.findById(access.getCaseId()) == null ? Map.of() : metadata(access);
    }

    private Member guest(String side) {
        Member m = new Member();
        // The visible nickname must never contain the private entry number.
        m.setNickname(side + "-" + UUID.randomUUID().toString().substring(0, 8));
        m.setPassword(hasher.hash("guest", UUID.randomUUID().toString()));
        m.setRole("USER"); m.setAccountType("GUEST"); m.setElo(1500);
        memberDao.insertGuest(m);
        return m;
    }

    private CaseAccess credential(Member member, TrialCase trial, String side, String pin) {
        String number;
        do { number = Long.toString(1_000_000_000L + RANDOM.nextLong(9_000_000_000L)); }
        while (accessDao.find(number) != null);
        CaseAccess a = new CaseAccess();
        a.setEntryNumber(number); a.setCaseId(trial.getCaseId()); a.setMemberId(member.getMemberId()); a.setSide(side);
        a.setPinHash(hasher.hash(number, pin));
        accessDao.insert(a);
        return a;
    }

    private Map<String, Object> issue(Member member, TrialCase trial, CaseAccess access) {
        if ("D".equals(access.getSide())) trial.setInviteCode(null);
        return Map.of("accessToken", jwt.issue(member.getMemberId(), member.getNickname(), member.getRole()),
            "member", member, "case", trial, "access", metadata(access));
    }
    private Map<String, Object> metadata(CaseAccess a) {
        TrialCase c = caseDao.findById(a.getCaseId());
        return Map.of("entryNumber", a.getEntryNumber(), "caseId", a.getCaseId(), "side", a.getSide(),
            "type", c != null && c.isConsultationOnly() ? "CONSULT" : "PRIVATE");
    }
    private AuthMember identity(Member m) { return new AuthMember(m.getMemberId(), m.getNickname(), m.getRole()); }
    private void validatePin(String pin) {
        if (pin == null || !pin.matches("[0-9]{4}")) throw ApiException.badRequest("비밀번호는 숫자 4자리입니다.");
    }
    private ApiException invalid() { return new ApiException(401, "입장번호 또는 비밀번호가 일치하지 않습니다."); }
    private ApiException locked() { return new ApiException(429, "비밀번호 입력 횟수를 초과했습니다. 5분 후 다시 시도하세요."); }
}
