package com.ssafy.court.service;

import com.ssafy.court.auth.*;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.*;
import com.ssafy.court.domain.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import java.time.LocalDateTime;
import java.util.List;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class CaseAccessServiceTest {
    CaseAccessDao access = mock(CaseAccessDao.class);
    MemberDao members = mock(MemberDao.class);
    CaseDao cases = mock(CaseDao.class);
    PinHasher hasher = new PinHasher("unit-test-only-pepper-never-used-in-production");
    CaseAccessService service;
    CaseAccess credential;

    @BeforeEach void setup() {
        JwtProvider jwt = new JwtProvider("unit-test-only-jwt-secret-at-least-32-characters", 12);
        service = new CaseAccessService(access, members, cases, mock(CaseService.class), jwt, hasher);
        credential = new CaseAccess();
        credential.setEntryNumber("1234567890"); credential.setSide("P"); credential.setMemberId(10); credential.setCaseId(100);
        credential.setPinHash(hasher.hash("1234567890", "0042"));
        when(access.lock("1234567890")).thenReturn(credential);
        Member member = new Member(); member.setMemberId(10L); member.setNickname("원고"); member.setRole("USER"); member.setStatus("ACTIVE");
        when(members.findById(10)).thenReturn(member);
        TrialCase trial = new TrialCase(); trial.setCaseId(100L); trial.setPlaintiffId(10L); trial.setDefendantId(11L);
        when(cases.findById(100)).thenReturn(trial);
    }
    @Test void leadingZeroPinSurvivesAndSuccessClearsFailures() {
        credential.setFailedAttempts(3);
        var response = service.login("1234567890", "0042");
        assertNotNull(response.get("accessToken"));
        assertEquals(0, credential.getFailedAttempts());
        verify(access).updateAttempts(credential);
    }
    @Test void fifthFailureLocksEvenCorrectPin() {
        credential.setFailedAttempts(4);
        assertEquals(429, assertThrows(ApiException.class, () -> service.login("1234567890", "1111")).getStatus());
        assertEquals(5, credential.getFailedAttempts());
        assertTrue(credential.getLockedUntil().isAfter(LocalDateTime.now()));
        assertEquals(429, assertThrows(ApiException.class, () -> service.login("1234567890", "0042")).getStatus());
        verify(access, times(1)).updateAttempts(credential);
    }
    @Test void expiredLockStartsANewAttemptWindow() {
        credential.setFailedAttempts(5); credential.setLockedUntil(LocalDateTime.now().minusSeconds(1));
        assertEquals(401, assertThrows(ApiException.class, () -> service.login("1234567890", "1111")).getStatus());
        assertEquals(1, credential.getFailedAttempts()); assertNull(credential.getLockedUntil());
    }
    @Test void pepperAndEntryNumberAreBoundToHash() {
        assertFalse(hasher.matches("9876543210", "0042", credential.getPinHash()));
        assertFalse(new PinHasher("different-test-pepper").matches("1234567890", "0042", credential.getPinHash()));
    }
    @Test void withdrawnMemberCannotReenterWithAnExistingPin() {
        members.findById(10).setStatus("WITHDRAWN");
        assertEquals(401, assertThrows(ApiException.class, () -> service.login("1234567890", "0042")).getStatus());
    }
    @Test void caseNumberRestoresOnlyTheMatchingSide() {
        CaseAccess other = new CaseAccess();
        other.setEntryNumber("9876543210"); other.setSide("D"); other.setMemberId(11); other.setCaseId(100);
        other.setPinHash(hasher.hash(other.getEntryNumber(), "0312"));
        when(access.lockByCaseNo("2026가소100")).thenReturn(List.of(other, credential));
        assertEquals(members.findById(10), service.login("2026가소100", "0042").get("member"));
        assertEquals(0, other.getFailedAttempts());
        other.setPinHash(hasher.hash(other.getEntryNumber(), "0042"));
        assertEquals(409, assertThrows(ApiException.class, () -> service.login("2026가소100", "0042")).getStatus());
        assertNotNull(service.login("1234567890", "0042").get("accessToken"));
    }

    @Test void caseNumberCannotBypassFailureLimit() {
        when(access.lockByCaseNo("2026가소100")).thenReturn(List.of(credential));
        credential.setFailedAttempts(4);
        assertEquals(429, assertThrows(ApiException.class, () -> service.login("2026가소100", "1111")).getStatus());
        assertEquals(429, assertThrows(ApiException.class, () -> service.login("2026가소100", "0042")).getStatus());
        assertEquals(429, assertThrows(ApiException.class, () -> service.login("1234567890", "0042")).getStatus());
    }

    @Test void malformedPinNeverTouchesDatabase() {
        assertEquals(400, assertThrows(ApiException.class, () -> service.login("1234567890", "42")).getStatus());
        verify(access, never()).lock(anyString());
    }
}
