package com.ssafy.court.service;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.algorithm.StratifiedSampler;
import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.PageResult;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.StatementDao;
import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.dao.VoteDao;
import com.ssafy.court.domain.CaseStatus;
import com.ssafy.court.domain.Statement;
import com.ssafy.court.domain.TrialCase;

import lombok.RequiredArgsConstructor;

/** 사건 접수 (F04), 피고 초대 (F05), 사건 조회 (F06), 메인 화면 */
@Service
@RequiredArgsConstructor
public class CaseService {

	public static final List<String> CATEGORIES = List.of("생활", "연애", "직장", "음식", "돈", "가족", "친구", "이웃");
	private static final String CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
	private static final SecureRandom RANDOM = new SecureRandom();

	private final CaseDao caseDao;
	private final StatementDao statementDao;
	private final VoteDao voteDao;
	private final VerdictDao verdictDao;
	private final TrialRecordService recordService;

	@Value("${court.trial.response-hours:24}")
	private int responseHours;

	@Transactional
	public TrialCase file(AuthMember me, String title, String category, String summary, String relation) {
		if (!CATEGORIES.contains(category)) throw ApiException.badRequest("카테고리를 선택하세요.");
		TrialCase c = new TrialCase();
		c.setTitle(TextSafety.mask(title.strip()));
		c.setCategory(category);
		c.setSummary(TextSafety.mask(summary.strip()));
		c.setRelation(optional(relation));
		c.setType("PRIVATE");
		c.setStatus(CaseStatus.FILED.name());
		c.setPlaintiffId(me.memberId());
		c.setInviteCode(newInviteCode());
		c.setResponseDeadline(LocalDateTime.now().plusHours(responseHours));
		caseDao.insert(c);
		assignCaseNo(c);
		return caseDao.findById(c.getCaseId());
	}

	/**
	 * 사건 정보 수정 (F1303) - 원고(작성자)만, 진술서를 하나도 확정하기 전까지 제목 · 분야 · 한 줄 요약을 고칠 수 있습니다.
	 * 진술서가 확정된 뒤에 요약이 바뀌면 진술서 · 변론과 내용이 어긋나므로 막습니다.
	 */
	@Transactional
	public TrialCase update(long caseId, AuthMember me, String title, String category, String summary, String relation) {
		TrialCase c = requireOwnCase(caseId, me, "수정");
		if (!CATEGORIES.contains(category)) throw ApiException.badRequest("카테고리를 선택하세요.");
		if (statementDao.findByCase(caseId).stream().anyMatch(Statement::isConfirmed)) {
			throw ApiException.conflict("진술서가 확정된 뒤에는 사건 내용을 고칠 수 없습니다.");
		}
		if (caseDao.updateInfo(c.getCaseId(), TextSafety.mask(title.strip()), category, TextSafety.mask(summary.strip()),
				optional(relation)) == 0) {
			throw ApiException.conflict("변론이 시작된 사건은 고칠 수 없습니다.");
		}
		return caseDao.findById(caseId);
	}

	/** 선택 입력 항목: 비어 있으면 null 로 저장합니다. */
	private static String optional(String value) {
		return value == null || value.isBlank() ? null : TextSafety.mask(value.strip());
	}

	private TrialCase requireOwnCase(long caseId, AuthMember me, String action) {
		TrialCase c = recordService.lockPreparingCase(caseId);
		if (c.isConsultationOnly()) throw ApiException.conflict("상담 기록은 사건 수정 대상이 아닙니다.");
		boolean owner = c.getPlaintiffId() != null && c.getPlaintiffId() == me.memberId();
		if (!owner && !me.isAdmin()) throw ApiException.forbidden("사건을 접수한 원고만 " + action + "할 수 있습니다.");
		if (!List.of(CaseStatus.FILED.name(), CaseStatus.CONSULTING.name()).contains(c.getStatus())) {
			throw ApiException.conflict("변론이 시작된 사건은 " + action + "할 수 없습니다.");
		}
		return c;
	}

	/** 사건번호: 2026가소123 */
	@Transactional
	public TrialCase consult(AuthMember me, String title, String category, String summary) {
		if (!CATEGORIES.contains(category)) throw ApiException.badRequest("상담 분야를 선택하세요.");
		TrialCase c = new TrialCase();
		c.setTitle(TextSafety.mask(title.strip()));
		c.setCategory(category);
		c.setSummary(TextSafety.mask(summary.strip()));
		c.setType("CONSULT");
		c.setStatus(CaseStatus.CONSULTING.name());
		c.setPlaintiffId(me.memberId());
		// No invitation or deadline: a private consultation never starts a trial automatically.
		caseDao.insert(c);
		caseDao.updateCaseNo(c.getCaseId(), "상담" + LocalDateTime.now().getYear() + "-" + c.getCaseId());
		return caseDao.findById(c.getCaseId());
	}

	public void assignCaseNo(TrialCase c) {
		String no = LocalDateTime.now().getYear() + "가소" + c.getCaseId();
		caseDao.updateCaseNo(c.getCaseId(), no);
		c.setCaseNo(no);
	}

	public PageResult<TrialCase> list(String status, String category, String type, String q, String sort, int page, int size) {
		size = Math.min(Math.max(size, 1), 50);
		List<TrialCase> items = caseDao.search(status, category, "PUBLIC", q, null, sort, size, PageResult.offset(page, size));
		return new PageResult<>(items, page, size, caseDao.count(status, category, "PUBLIC", q, null));
	}

	/** 법정(사건 상세) - 진술서는 확정된 것만, 당사자는 자기 진술서도 볼 수 있습니다. */
	public Map<String, Object> detail(long caseId, AuthMember viewer) {
		TrialCase c = recordService.requireReadableCase(caseId, viewer);
		Long viewerId = viewer == null ? null : viewer.memberId();
		if (c.isBlinded() && (viewer == null || !viewer.isAdmin())) throw ApiException.forbidden("신고 처리로 가려진 사건입니다.");
		caseDao.increaseView(caseId);
		String mySide = c.sideOf(viewerId);
		if (!c.isParty(viewerId) && c.getInviteCode() != null) c.setInviteCode(null); // 초대 코드는 원고만
		if (mySide != null && "D".equals(mySide)) c.setInviteCode(null);

		Map<String, Object> d = new LinkedHashMap<>();
		d.put("case", c);
		d.put("statusLabel", CaseStatus.valueOf(c.getStatus()).label());
		d.put("mySide", mySide);
		List<Statement> all = statementDao.findByCase(caseId);
		var items = statementDao.findCaseItems(caseId);
		List<Map<String, Object>> statements = all.stream()
				.filter(s -> s.isConfirmed() || s.getSide().equals(mySide))
				.map(s -> {
					s.setItems(items.stream().filter(i -> s.getStatementId().equals(i.getStatementId())).toList());
					return statementView(s);
				}).toList();
		d.put("statements", statements);
		d.put("arguments", HuddleService.hideOthersPlans(recordService.arguments(caseId), mySide));
		d.put("myVote", viewerId == null ? null : voteDao.findMine(caseId, viewerId));
		d.put("canVote", viewerId != null && mySide == null && CaseStatus.DELIBERATING.name().equals(c.getStatus())
				&& c.getVoteDeadline() != null && c.getVoteDeadline().isAfter(LocalDateTime.now()));
		d.put("verdicts", verdictDao.findByCase(caseId).stream().map(v -> Map.of("instance", v.getInstance(), "ruling", v.getRuling(),
				"isMatched", v.getIsMatched() == null ? "" : v.getIsMatched())).toList());
		d.put("myReaction", viewerId == null ? null : voteDao.myReaction("CASE", caseId, viewerId));
		if (mySide != null) {
			d.put("jury", JuryConsentService.view(c, mySide, all));
		}
		return d;
	}

	private Map<String, Object> statementView(Statement s) {
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("side", s.getSide());
		m.put("confirmed", s.isConfirmed());
		m.put("publicDefender", s.isPublicDefender());
		m.put("lines", recordService.statementLines(s));
		return m;
	}

	public Map<String, Object> invite(String code) {
		TrialCase c = caseDao.findByInviteCode(code);
		if (c == null) throw ApiException.notFound("초대");
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("caseId", c.getCaseId());
		m.put("caseNo", c.getCaseNo());
		m.put("title", c.getTitle());
		m.put("category", c.getCategory());
		m.put("summary", c.getSummary());
		m.put("plaintiffNickname", c.getPlaintiffNickname());
		m.put("responseDeadline", c.getResponseDeadline());
		m.put("accepted", c.getDefendantId() != null);
		m.put("status", c.getStatus());
		return m;
	}

	@Transactional
	public TrialCase accept(String code, AuthMember me) {
		TrialCase c = caseDao.findByInviteCode(code);
		if (c == null) throw ApiException.notFound("초대");
		if (me.memberId() == c.getPlaintiffId()) throw ApiException.badRequest("원고는 자기 사건의 피고가 될 수 없습니다.");
		if (c.getDefendantId() != null) {
			if (c.getDefendantId() == me.memberId()) return c;
			throw ApiException.conflict("이미 다른 피고가 응소한 사건입니다.");
		}
		if (!List.of("FILED", "CONSULTING").contains(c.getStatus())) throw ApiException.conflict("이미 국선변호인이 배정되어 변론이 시작된 사건입니다.");
		if (caseDao.acceptInvite(c.getCaseId(), me.memberId()) == 0) throw ApiException.conflict("응소하지 못했습니다. 다시 시도하세요.");
		return caseDao.findById(c.getCaseId());
	}

	/** 메인 (S01) - 오늘의 사건, 심리 중인 사건(층화 무작위 추출), 인기 판결 */
	public Map<String, Object> home(AuthMember viewer) {
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("todayCases", caseDao.latestPublic(3));
		List<TrialCase> deliberating = caseDao.deliberating(viewer == null ? null : viewer.memberId());
		m.put("deliberating", StratifiedSampler.sample(deliberating, TrialCase::getVoteCount, 6, new Random()));
		m.put("popular", caseDao.popularSentenced(5));
		return m;
	}

	private String newInviteCode() {
		StringBuilder sb = new StringBuilder();
		for (int i = 0; i < 8; i++) sb.append(CODE_CHARS.charAt(RANDOM.nextInt(CODE_CHARS.length())));
		return sb.toString();
	}
}
