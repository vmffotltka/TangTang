package com.ssafy.court.service;

import java.time.LocalDateTime;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.domain.TrialCase;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class CaseLifecycleServiceTest {
    final CaseDao cases = mock(CaseDao.class);
    final TrialRecordService records = mock(TrialRecordService.class);
    final CaseLifecycleService service = new CaseLifecycleService(cases, records);
    final AuthMember plaintiff = new AuthMember(1, "P", "USER");
    final AuthMember defendant = new AuthMember(2, "D", "USER");
    final AuthMember outsider = new AuthMember(3, "X", "ADMIN");
    TrialCase trial;

    @BeforeEach void setup() {
        trial = new TrialCase();
        trial.setCaseId(100L); trial.setPlaintiffId(1L); trial.setDefendantId(2L); trial.setStatus("CONSULTING");
        when(cases.lockById(100)).thenReturn(trial);
        when(cases.findById(100)).thenReturn(trial);
        when(records.requireReadableCase(eq(100L), any())).thenReturn(trial);
        when(cases.requestClosure(eq(100L), anyString(), anyLong())).thenAnswer(inv -> {
            trial.setClosureRequestId(inv.getArgument(1)); trial.setClosureRequestedBy(inv.getArgument(2));
            trial.setClosureRequestedAt(LocalDateTime.now()); return 1;
        });
        when(cases.clearClosure(eq(100L), anyString())).thenAnswer(inv -> { clear(); return 1; });
        when(cases.closeByAgreement(eq(100L), anyString())).thenAnswer(inv -> {
            trial.setStatus("CLOSED"); trial.setClosedAt(LocalDateTime.now()); clear(); return 1;
        });
    }

    void clear() { trial.setClosureRequestId(null); trial.setClosureRequestedBy(null); trial.setClosureRequestedAt(null); }
    void fails(int status, org.junit.jupiter.api.function.Executable action) {
        assertEquals(status, assertThrows(ApiException.class, action).getStatus());
    }

    @Test void onlyCreatorCanDeleteBeforeJoin() {
        trial.setDefendantId(null);
        when(cases.deleteUnjoined(100, 1)).thenReturn(1);
        assertEquals(true, service.state(100, plaintiff).get("canDelete"));
        fails(403, () -> service.delete(100, outsider));
        service.delete(100, plaintiff);
        verify(cases).deleteUnjoined(100, 1);
    }
    @Test void joinedOrFinishedCasesCannotBeDeleted() {
        fails(409, () -> service.delete(100, plaintiff));
        fails(403, () -> service.delete(100, defendant));
        trial.setDefendantId(null); trial.setStatus("SENTENCED");
        fails(409, () -> service.delete(100, plaintiff));
        verify(cases, never()).deleteUnjoined(anyLong(), anyLong());
    }
    @Test void requestIsIdempotentAndNeedsTheOtherParty() {
        String id = (String) service.request(100, plaintiff).get("requestId");
        assertEquals(id, service.request(100, plaintiff).get("requestId"));
        assertEquals(true, service.state(100, defendant).get("canRespond"));
        fails(409, () -> service.request(100, defendant));
        fails(403, () -> service.respond(100, id, true, plaintiff));
        fails(403, () -> service.respond(100, id, true, outsider));
        verify(cases, times(1)).requestClosure(eq(100L), anyString(), eq(1L));
    }
    @Test void staleResponseCannotApproveANewRequest() {
        String first = (String) service.request(100, plaintiff).get("requestId");
        service.cancel(100, first, plaintiff);
        String second = (String) service.request(100, plaintiff).get("requestId");
        assertNotEquals(first, second);
        fails(409, () -> service.respond(100, first, true, defendant));
        assertEquals("CLOSED", service.respond(100, second, true, defendant).get("status"));
        assertNotNull(trial.getClosedAt());
        assertEquals(false, service.state(100, plaintiff).get("canDelete"));
        assertEquals(false, service.state(100, plaintiff).get("canRequestClose"));
    }
    @Test void rejectionKeepsTrialOpenAndOnlyRequesterCanCancel() {
        String id = (String) service.request(100, defendant).get("requestId");
        fails(403, () -> service.cancel(100, id, plaintiff));
        service.respond(100, id, false, plaintiff);
        assertEquals("CONSULTING", trial.getStatus()); assertNull(trial.getClosureRequestId());
        assertEquals(true, service.state(100, defendant).get("canRequestClose"));
    }
    @Test void finalizationOrDeletionInvalidatesPendingActions() {
        String id = (String) service.request(100, plaintiff).get("requestId");
        trial.setStatus("SENTENCED");
        fails(409, () -> service.respond(100, id, true, defendant));
        when(cases.lockById(100)).thenReturn(null);
        fails(404, () -> service.request(100, plaintiff));
    }
    @Test void unjoinedTrialUsesDeletionInsteadOfClosureRequest() {
        trial.setDefendantId(null);
        fails(409, () -> service.request(100, plaintiff));
        verify(cases, never()).requestClosure(anyLong(), anyString(), anyLong());
    }
}
