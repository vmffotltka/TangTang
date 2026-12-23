package com.ssafy.court.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;
import java.util.List;
import org.junit.jupiter.api.Test;
import com.ssafy.court.agent.ConsultAgent;
import com.ssafy.court.agent.Prompts;
import com.ssafy.court.ai.AiGateway;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.*;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.tool.ConsultTools;

class StandaloneConsultationTest {
    @Test void consultationHasNoOpponentInvitationOrTrialDeadline() {
        CaseDao dao = mock(CaseDao.class);
        when(dao.insert(any())).thenAnswer(invocation -> {
            TrialCase c = invocation.getArgument(0);
            assertEquals("CONSULT", c.getType());
            assertEquals("CONSULTING", c.getStatus());
            assertNull(c.getInviteCode());
            assertNull(c.getResponseDeadline());
            assertNull(c.getDefendantId());
            c.setCaseId(10L);
            return 1;
        });
        var service = new CaseService(dao, mock(StatementDao.class), mock(VoteDao.class),
            mock(VerdictDao.class), mock(TrialRecordService.class));
        service.consult(new AuthMember(1, "의뢰인", "USER"), "상담", "생활", "상황");
        verify(dao).updateCaseNo(eq(10L), startsWith("상담"));
    }

    @Test void unavailableAiDoesNotManufactureAnAnswerOrCreateAStatement() {
        FactSlotService facts = mock(FactSlotService.class);
        ConsultAgent agent = new ConsultAgent(mock(AiGateway.class), new Prompts(),
            mock(ConsultTools.class), facts, mock(TrialRecordService.class), mock(com.ssafy.court.legal.LegalSearchService.class),
            mock(com.ssafy.court.legal.LegalReranker.class));
        TrialCase c = new TrialCase(); c.setType("CONSULT");
        String reply = agent.fallbackReply(c, "P", List.of(), "근거가 무엇인가요?");
        assertTrue(reply.contains("현재 AI 응답 연결을 사용할 수 없습니다"));
        verifyNoInteractions(facts);
    }

    @Test void onlyConsultationOwnerCanFinishWithoutAnotherParty() {
        CaseDao dao = mock(CaseDao.class);
        TrialCase c = new TrialCase(); c.setCaseId(10L); c.setType("CONSULT");
        c.setStatus("CONSULTING"); c.setPlaintiffId(1L);
        when(dao.lockById(10)).thenReturn(c);
        when(dao.findById(10)).thenReturn(c);
        when(dao.finishConsultation(10)).thenAnswer(invocation -> { c.setStatus("CLOSED"); return 1; });
        var service = new CaseLifecycleService(dao, mock(TrialRecordService.class));
        assertEquals(403, assertThrows(ApiException.class,
            () -> service.finishConsultation(10, new AuthMember(2, "외부인", "USER"))).getStatus());
        assertEquals("CLOSED", service.finishConsultation(10, new AuthMember(1, "의뢰인", "USER")).get("status"));
        assertFalse((Boolean) service.finishConsultation(10, new AuthMember(1, "의뢰인", "USER")).get("canFinishConsultation"));
        verify(dao, times(1)).finishConsultation(10);
        c.setType("PRIVATE"); c.setStatus("CONSULTING");
        assertEquals(409, assertThrows(ApiException.class,
            () -> service.finishConsultation(10, new AuthMember(1, "원고", "USER"))).getStatus());
    }
}
