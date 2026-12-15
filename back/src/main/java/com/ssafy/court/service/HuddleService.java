package com.ssafy.court.service;

import java.time.LocalDateTime;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CompletionException;
import java.util.concurrent.ConcurrentHashMap;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import com.ssafy.court.agent.LawyerAgent;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.JsonUtil;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.ArgumentDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.domain.Argument;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;

/**
 * 작전 회의 (F11) - 1 · 2라운드가 끝나면 휴정하고, 내 변호사가 판세와 다음 작전 3가지를 귓속말합니다.
 * 당사자는 작전을 고르거나 직접 지시하거나(사실을 더 알려 줘도 됨) 변호사에게 맡깁니다.
 * 양측이 모두 마치면 바로 다음 라운드를 씁니다. 상대가 오지 않으면 일정 시간 뒤 기다리지 않고 진행할 수 있습니다.
 * 상대는 내 작전을 볼 수 없습니다 (변론에는 "작전 반영" 표시만 남음).
 */
@Service
@RequiredArgsConstructor
public class HuddleService {

	private final CaseDao caseDao;
	private final StatementDao statementDao;
	private final ArgumentDao argumentDao;
	private final LawyerAgent lawyerAgent;
	private final DebateService debateService;
	private final TrialRecordService recordService;
	/** 같은 제안을 두 번 만들지 않도록 - 화면을 연달아 열어도 AI 는 한 번 */
	private final Map<String, CompletableFuture<LawyerAgent.Huddle>> drafting = new ConcurrentHashMap<>();

	@Value("${court.trial.huddle-wait-minutes:3}")
	private int waitMinutes = 3;

	/** 지금 작전 회의 중인지 - 1 · 2라운드 양측 변론이 다 나왔고 다음 라운드를 쓰기 전 */
	public boolean isOpen(TrialCase c) {
		return "ARGUING".equals(c.getStatus()) && c.getCurrentRound() >= 1 && c.getCurrentRound() <= 2
				&& debateService.roundComplete(c) && !debateService.isRunning(c.getCaseId());
	}

	/** 법정 화면에 넣는 내 작전 회의 상태 (당사자에게만) */
	public Map<String, Object> status(TrialCase c, String side) {
		if (side == null || !isOpen(c)) return null;
		int round = c.getCurrentRound();
		Statement mine = statementDao.find(c.getCaseId(), side), other = statementDao.find(c.getCaseId(), TrialRecordService.opposite(side));
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("round", round);
		m.put("ready", mine != null && mine.getReadyRound() >= round);
		m.put("opponentReady", other != null && other.getReadyRound() >= round);
		m.put("opponentAi", other == null || other.isPublicDefender());
		m.put("opensAt", opensAt(c));
		return m;
	}

	/** 내 변호사의 제안 - 라운드마다 처음 열 때 만들고 저장합니다. */
	public Map<String, Object> open(long caseId, AuthMember me) {
		TrialCase c = recordService.requireCase(caseId);
		String side = StatementService.requireSide(c, me);
		if (!isOpen(c)) throw ApiException.conflict("지금은 작전 회의 시간이 아닙니다.");
		Statement s = statementDao.find(caseId, side);
		if (s == null) throw ApiException.conflict("진술서를 먼저 제출하세요.");
		LawyerAgent.Huddle huddle = saved(s, c.getCurrentRound());
		if (huddle == null) {
			String key = caseId + side + c.getCurrentRound();
			CompletableFuture<LawyerAgent.Huddle> mine = new CompletableFuture<>();
			CompletableFuture<LawyerAgent.Huddle> f = drafting.putIfAbsent(key, mine);
			if (f == null) { // 내가 처음 - 직접 만들고, 그사이 같은 화면을 연 요청은 결과를 기다립니다
				f = mine;
				try {
					LawyerAgent.Huddle made = lawyerAgent.huddle(c, side, c.getCurrentRound());
					statementDao.saveHuddle(s.getStatementId(), JsonUtil.write(made));
					mine.complete(made);
				} catch (RuntimeException e) {
					mine.completeExceptionally(e);
				} finally {
					drafting.remove(key, mine);
				}
			}
			try {
				huddle = f.join();
			} catch (CompletionException e) {
				throw e.getCause() instanceof RuntimeException r ? r : e;
			}
		}
		Map<String, Object> m = new LinkedHashMap<>(status(c, side));
		m.put("read", huddle.read());
		m.put("options", huddle.options());
		m.put("question", huddle.question());
		return m;
	}

	/**
	 * 작전 회의를 마칩니다. instruction 이 비어 있으면 변호사에게 맡깁니다.
	 * 양측이 다 마쳤거나 상대가 AI 이거나 기다릴 만큼 기다렸으면 다음 라운드를 시작합니다.
	 */
	@Transactional
	public Map<String, Object> finish(long caseId, AuthMember me, String instruction) {
		TrialCase c = caseDao.lockById(caseId);
		if (c == null) throw ApiException.notFound("사건");
		String side = StatementService.requireSide(c, me);
		if (!isOpen(c)) throw ApiException.conflict("지금은 작전 회의 시간이 아닙니다.");
		String text = instruction == null || instruction.isBlank() ? null : TextSafety.mask(instruction.strip());
		if (text != null && TextSafety.isToxic(text)) throw ApiException.badRequest("변호사에게 전할 말에 부적절한 표현이 있습니다.");
		Statement s = statementDao.find(caseId, side);
		if (s == null) throw ApiException.conflict("진술서를 먼저 제출하세요.");
		if (statementDao.finishHuddle(s.getStatementId(), c.getCurrentRound(), text) == 0 && text != null) {
			throw ApiException.conflict("이번 휴정의 작전은 이미 정했습니다.");
		}
		boolean start = canStart(c, side);
		if (start) startAfterCommit(caseId);
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("ok", true);
		m.put("round", start ? c.getCurrentRound() + 1 : c.getCurrentRound());
		m.put("waiting", !start);
		m.put("opensAt", opensAt(c));
		return m;
	}

	private boolean canStart(TrialCase c, String side) {
		Statement other = statementDao.find(c.getCaseId(), TrialRecordService.opposite(side));
		if (other == null || other.isPublicDefender() || other.getReadyRound() >= c.getCurrentRound()) return true;
		LocalDateTime opens = opensAt(c);
		return opens == null || !opens.isAfter(LocalDateTime.now());
	}

	/** 상대를 기다리지 않고 진행할 수 있는 시각 - 이번 라운드 마지막 변론 + 대기 시간 */
	private LocalDateTime opensAt(TrialCase c) {
		return argumentDao.findByCase(c.getCaseId()).stream().filter(a -> a.getRound() == c.getCurrentRound()).map(Argument::getCreatedAt)
				.filter(Objects::nonNull).max(Comparator.naturalOrder()).map(t -> t.plusMinutes(waitMinutes)).orElse(null);
	}

	private void startAfterCommit(long caseId) {
		if (!TransactionSynchronizationManager.isSynchronizationActive()) {
			debateService.advanceAsync(caseId);
			return;
		}
		TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
			@Override public void afterCommit() { debateService.advanceAsync(caseId); }
		});
	}

	private static LawyerAgent.Huddle saved(Statement s, int round) {
		if (s.getHuddle() == null) return null;
		try {
			LawyerAgent.Huddle h = JsonUtil.read(s.getHuddle(), LawyerAgent.Huddle.class);
			return h.round() == round ? h : null;
		} catch (IllegalArgumentException e) {
			return null;
		}
	}

	/** 상대에게는 작전 내용을 감춥니다. */
	public static List<Argument> hideOthersPlans(List<Argument> arguments, String viewerSide) {
		for (Argument a : arguments) {
			if (a.getInstruction() != null && !a.getSide().equals(viewerSide)) {
				a.setInstructed(true);
				a.setInstruction(null);
			}
		}
		return arguments;
	}
}
