package com.ssafy.court.service;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.Executor;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import com.ssafy.court.agent.ConsultAgent;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.ConsultDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.ConsultMessage;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.legal.LegalSearchService;

import lombok.extern.slf4j.Slf4j;

/** AI 변호사 상담 (F07) - 응답은 SSE 로 토큰 단위 스트리밍 (NF06), 끝나면 전체 응답과 체크리스트를 보냅니다. */
@Slf4j
@Service
public class ConsultService {

	private final CaseDao caseDao;
	private final ConsultDao consultDao;
	private final StatementDao statementDao;
	private final ConsultAgent consultAgent;
	private final FactSlotService factSlotService;
	private final TrialRecordService recordService;
	private final Executor executor;
	private final TransactionTemplate transactions;
	private final LegalSearchService legalSearch;

	public ConsultService(CaseDao caseDao, ConsultDao consultDao, StatementDao statementDao, ConsultAgent consultAgent,
			FactSlotService factSlotService, TrialRecordService recordService, @Qualifier("consultExecutor") Executor executor, TransactionTemplate transactions,
			LegalSearchService legalSearch) {
		this.legalSearch = legalSearch;
		this.caseDao = caseDao;
		this.consultDao = consultDao;
		this.statementDao = statementDao;
		this.consultAgent = consultAgent;
		this.factSlotService = factSlotService;
		this.recordService = recordService;
		this.executor = executor;
		this.transactions = transactions;
	}

	public Map<String, Object> history(long caseId, AuthMember me) {
		TrialCase c = recordService.requireCase(caseId);
		String side = StatementService.requireSide(c, me);
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("case", c);
		m.put("side", side);
		List<ConsultMessage> messages = consultDao.findBySide(caseId, side);
		messages.stream().filter(msg -> "AI".equals(msg.getRole())).forEach(msg -> msg.setLaws(legalSearch.mentionedIn(msg.getContent())));
		m.put("messages", messages);
		m.put("checklist", c.isConsultationOnly() ? List.of() : checklist(caseId, side));
		Statement s = statementDao.find(caseId, side);
		m.put("confirmed", s != null && s.isConfirmed());
		return m;
	}

	@Transactional
	public SseEmitter send(long caseId, AuthMember me, String message) {
		TrialCase c = recordService.lockPreparingCase(caseId);
		String side = StatementService.requireSide(c, me);
		if (!List.of("FILED", "CONSULTING").contains(c.getStatus())) throw ApiException.conflict("상담 단계가 끝난 사건입니다.");
		Statement s = statementDao.find(caseId, side);
		if (s != null && s.isConfirmed()) throw ApiException.conflict("진술서를 확정한 뒤에는 상담할 수 없습니다.");
		if ("FILED".equals(c.getStatus())) caseDao.transition(caseId, "FILED", "CONSULTING");

		List<ConsultMessage> history = consultDao.findBySide(caseId, side);
		String userText = TextSafety.mask(message.strip());
		consultDao.insert(ConsultMessage.of(caseId, me.memberId(), side, "USER", userText));

		SseEmitter emitter = new SseEmitter(120_000L);
		executor.execute(() -> {
			StringBuilder full = new StringBuilder();
			try {
				consultAgent.stream(c, side, history, userText).toStream().forEach(token -> {
					full.append(token);
					sendEvent(emitter, "token", token);
				});
			} catch (RuntimeException e) {
				log.warn("[상담] 스트리밍 실패 - 규칙 기반 응답으로 대체: {}", e.toString());
				if (full.isEmpty()) {
					String reply = consultAgent.fallbackReply(c, side, history, userText);
					full.append(reply);
					sendEvent(emitter, "token", reply);
				}
			}
			Boolean saved = transactions.execute(tx -> {
				TrialCase current = caseDao.lockById(caseId);
				if (current == null || current.isEnded()) return false;
				consultDao.insert(ConsultMessage.of(caseId, null, side, "AI", TextSafety.mask(full.toString())));
				return true;
			});
			if (!Boolean.TRUE.equals(saved)) {
					sendEvent(emitter, "error", "상담이 종료되었습니다. 저장된 기록을 확인해주세요.");
				emitter.complete();
				return;
			}
			sendEvent(emitter, "done", Map.of("checklist", c.isConsultationOnly() ? List.of() : checklist(caseId, side),
					"laws", legalSearch.mentionedIn(full.toString())));
			emitter.complete();
		});
		return emitter;
	}

	private List<Map<String, Object>> checklist(long caseId, String side) {
		Map<String, String> filled = factSlotService.filledSlots(caseId, side);
		String relation = factSlotService.knownRelation(caseId);
		if (relation != null) filled.putIfAbsent("WHO", relation + " (접수 때 적은 관계)");
		return FactSlotService.SLOTS.entrySet().stream().map(e -> {
			Map<String, Object> m = new LinkedHashMap<>();
			m.put("slot", e.getKey());
			m.put("label", e.getValue());
			m.put("content", filled.get(e.getKey()));
			m.put("optional", FactSlotService.OPTIONAL.contains(e.getKey()));
			return m;
		}).toList();
	}

	private static void sendEvent(SseEmitter emitter, String name, Object data) {
		try {
			emitter.send(SseEmitter.event().name(name).data(data));
		} catch (IOException | IllegalStateException e) {
			// 사용자가 화면을 떠난 경우 - 응답은 DB 에 저장되므로 무시
		}
	}
}
