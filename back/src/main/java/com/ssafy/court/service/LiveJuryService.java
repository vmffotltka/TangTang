package com.ssafy.court.service;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executor;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.JwtProvider;
import com.ssafy.court.auth.PinHasher;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.common.TextSafety;
import com.ssafy.court.dao.BoardDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.LiveDao;
import com.ssafy.court.dao.MemberDao;
import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.domain.LiveSession;
import com.ssafy.court.domain.Member;
import com.ssafy.court.domain.Post;
import com.ssafy.court.domain.TrialCase;
import com.ssafy.court.domain.Verdict;

import lombok.extern.slf4j.Slf4j;

/**
 * 라이브 배심 - 발표장에서 청중이 QR 로 들어와 배심원이 됩니다.
 * 진행자(관리자)가 심리 중인 공개 사건을 띄움 → 청중 투표(블라인드: 표 수와 한 줄 의견만 보임)
 * → 마감 · 공개: 실제 판결(AI 판사)을 내리고 청중 다수결과 함께 공개, 배심원 Elo 를 바로 정산
 * → 여러 사건을 이어 하면 "족집게 배심원" (AI 판결을 가장 많이, 빨리 맞힌 사람) TOP 3.
 */
@Slf4j
@Service
public class LiveJuryService {

	private static final String CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // 0 · O · 1 · I 빼기
	private static final SecureRandom RANDOM = new SecureRandom();

	private static final List<String> NICKNAMES = List.of(
			"깻잎논쟁러", "탕수육찍먹파", "민트초코수호자", "정시퇴근요정", "더치페이장인", "양말뒤집개", "카톡읽씹금지", "배달팁감별사",
			"층간소음연구가", "우산반납러", "냉장고정리왕", "주말늦잠러", "단톡방관찰자", "분리수거반장", "택배지킴이", "라면물조절사",
			"에어컨27도파", "엘리베이터매너", "생일챙김러", "소소한판사",
			"반반치킨러", "우유먼저파", "주차선수호", "조용한방청객", "공정한한표", "커피셔틀", "기차창가석", "답장빠른편",
			"회식불참러", "물티슈챙김", "신발정리왕", "휴지심교체", "장바구니파", "알람다섯개", "월요병환자", "동네고양이",
			"버스앞자리", "계란반숙파", "조별과제장", "평화주의자");
	private static final List<String> PREFIXES = List.of("졸린", "배고픈", "느긋한", "바쁜", "꿈꾸는", "퇴근한", "진지한", "수줍은", "신난", "든든한");

	private final LiveDao liveDao;
	private final CaseDao caseDao;
	private final BoardDao boardDao;
	private final MemberDao memberDao;
	private final VerdictDao verdictDao;
	private final VerdictService verdictService;
	private final RankingService rankingService;
	private final LiveHub hub;
	private final LiveJoinLimiter limiter;
	private final JwtProvider jwt;
	private final PinHasher hasher;
	private final Executor executor;
	private final int maxJurors;
	private final int voteMinutes;
	/** 판결 실패 이유 (FAILED 일 때 화면에 보임) - 세션 코드 → 메시지 */
	private final Map<String, String> failures = new ConcurrentHashMap<>();

	public LiveJuryService(LiveDao liveDao, CaseDao caseDao, BoardDao boardDao, MemberDao memberDao, VerdictDao verdictDao, VerdictService verdictService,
			RankingService rankingService, LiveHub hub, LiveJoinLimiter limiter, JwtProvider jwt, PinHasher hasher,
			@Qualifier("taskExecutor") Executor executor, @Value("${court.live.max-jurors:500}") int maxJurors,
			@Value("${court.live.vote-minutes:30}") int voteMinutes) {
		this.liveDao = liveDao; this.caseDao = caseDao; this.boardDao = boardDao; this.memberDao = memberDao; this.verdictDao = verdictDao;
		this.verdictService = verdictService; this.rankingService = rankingService; this.hub = hub; this.limiter = limiter;
		this.jwt = jwt; this.hasher = hasher; this.executor = executor; this.maxJurors = maxJurors; this.voteMinutes = voteMinutes;
		hub.source(this::snapshot);
	}

	// ------------------------------------------------------------ 진행자

	@Transactional
	public Map<String, Object> create(AuthMember me) {
		requireAdmin(me);
		LiveSession s = new LiveSession();
		s.setHostId(me.memberId());
		do s.setCode(randomCode()); while (liveDao.findByCode(s.getCode()) != null);
		liveDao.insert(s);
		return Map.of("code", s.getCode());
	}

	/** 사건 띄우기 - 심리 중(DELIBERATING)인 공개 사건만. 이미 띄웠던 사건은 다시 못 띄웁니다 (점수가 두 번 셈). */
	@Transactional
	public Map<String, Object> open(String code, AuthMember me, long caseId) {
		LiveSession s = requireHost(liveDao.lockByCode(code), me);
		if (List.of("VOTING", "JUDGING").contains(s.getPhase())) throw ApiException.conflict("지금 사건을 먼저 마감하세요.");
		TrialCase c = caseDao.lockById(caseId);
		if (c == null || !c.isPublicCase() || c.isBlinded()) throw ApiException.badRequest("공개된 사건만 띄울 수 있습니다.");
		if (!"DELIBERATING".equals(c.getStatus())) throw ApiException.conflict("배심원 심리 중인 사건만 띄울 수 있습니다.");
		if (liveDao.roundCount(s.getSessionId(), caseId) > 0) throw ApiException.conflict("이 세션에서 이미 띄운 사건입니다.");
		LocalDateTime now = LocalDateTime.now();
		if (c.getVoteDeadline() != null && !c.getVoteDeadline().isAfter(now)) throw ApiException.conflict("이미 투표가 마감된 사건입니다.");
		LocalDateTime until = now.plusMinutes(voteMinutes);
		if (c.getVoteDeadline() == null || (c.getVoteDeadline().isAfter(now.plusMinutes(1)) && c.getVoteDeadline().isBefore(until))) caseDao.updateVoteDeadline(caseId, until);
		liveDao.open(s.getSessionId(), caseId);
		liveDao.insertRound(s.getSessionId(), caseId);
		failures.remove(code);
		hub.watch(code, caseId);
		hub.touch(code);
		return snapshot(code);
	}

	/**
	 * 마감 · 공개 - 투표를 닫고(마감 시각 = 지금) 판결을 백그라운드에서 내린 뒤 공개합니다.
	 * 판결이 실패하면(AI 오류) FAILED 로 두고, 다시 누르면 휴정(RECESS) 사건을 다시 판결합니다.
	 */
	public Map<String, Object> close(String code, AuthMember me) {
		LiveSession s = requireHost(liveDao.findByCode(code), me);
		String from = s.getPhase();
		if (!List.of("VOTING", "FAILED").contains(from) || s.getCaseId() == null) throw ApiException.conflict("마감할 투표가 없습니다.");
		if (liveDao.transition(s.getSessionId(), from, "JUDGING") == 0) throw ApiException.conflict("이미 마감 중입니다.");
		if ("VOTING".equals(from)) {
			caseDao.updateVoteDeadline(s.getCaseId(), LocalDateTime.now());
			liveDao.closeRound(s.getSessionId(), s.getCaseId());
		}
		failures.remove(code);
		hub.touch(code);
		long sessionId = s.getSessionId();
		long caseId = s.getCaseId();
		executor.execute(() -> reveal(code, sessionId, caseId));
		return snapshot(code);
	}

	void reveal(String code, long sessionId, long caseId) {
		try {
			TrialCase c = caseDao.findById(caseId);
			// 판결 확정 Job 이 먼저 판결했으면 그 판결을 그대로 공개합니다.
			if (c != null && List.of("DELIBERATING", "RECESS").contains(c.getStatus())) verdictService.judge(caseId);
			c = caseDao.findById(caseId);
			if (c == null || !"SENTENCED".equals(c.getStatus())) throw new IllegalStateException("판결이 확정되지 않았습니다.");
			// 랭킹 정산 Job 과 겹치지 않게, 이미 정산된 사건은 건너뜁니다.
			if (liveDao.eloRows(caseId) == 0) rankingService.settleElo(c);
			liveDao.transition(sessionId, "JUDGING", "REVEALED");
		} catch (RuntimeException e) {
			log.warn("[라이브] {} 사건 {} 판결 실패: {}", code, caseId, e.getMessage());
			failures.put(code, "판결을 내리지 못했습니다. 잠시 뒤 다시 [마감 · 공개]를 누르세요.");
			liveDao.transition(sessionId, "JUDGING", "FAILED");
		}
		hub.touch(code);
	}

	// ------------------------------------------------------------ 청중

	/** 입장 - 로그인했으면 그 계정으로, 아니면 이름만 받아 손님 배심원 계정을 만들어 줍니다. */
	@Transactional
	public Map<String, Object> join(String code, String name, AuthMember viewer, String clientKey) {
		LiveSession s = liveDao.findByCode(code == null ? "" : code.toUpperCase());
		if (s == null) throw ApiException.notFound("라이브 배심");
		String display = displayName(name);
		Map<String, Object> result = new LinkedHashMap<>();
		long memberId;
		if (viewer != null) {
			memberId = viewer.memberId();
			String existing = liveDao.jurorName(s.getSessionId(), memberId);
			if (existing != null) display = existing;
		} else {
			if (liveDao.jurorCount(s.getSessionId()) >= maxJurors) throw ApiException.conflict("배심원석이 가득 찼습니다.");
			Member guest = issueGuest(clientKey, result);
			memberId = guest.getMemberId();
			if (name == null || name.isBlank()) display = guest.getNickname();
		}
		liveDao.insertJuror(s.getSessionId(), memberId, display);
		hub.touch(s.getCode());
		result.put("code", s.getCode());
		result.put("name", display);
		return result;
	}

	/** 일반 재판도 라이브와 같은 손님 세션으로 투표와 댓글을 남깁니다. */
	@Transactional
	public Map<String, Object> joinCase(long caseId, AuthMember viewer, String clientKey) {
		if (viewer != null) throw ApiException.conflict("이미 입장했습니다. 현재 이름으로 참여해 주세요.");
		TrialCase c = caseDao.findById(caseId);
		if (c == null || !c.isPublicCase() || c.isBlinded()) throw ApiException.notFound("공개 재판");
		boolean voting = "DELIBERATING".equals(c.getStatus()) && c.getVoteDeadline() != null && c.getVoteDeadline().isAfter(LocalDateTime.now());
		if (!voting && !"SENTENCED".equals(c.getStatus()))
			throw ApiException.conflict("지금은 배심원으로 참여할 수 없습니다.");
		return guestSession(clientKey);
	}

	@Transactional
	public Map<String, Object> joinBoard(long boardId, AuthMember viewer, String clientKey) {
		if (viewer != null) throw ApiException.conflict("현재 이름으로 참여해 주세요.");
		Post post = boardDao.findById(boardId);
		if (post == null || post.isBlinded()) throw ApiException.notFound("게시글");
		return guestSession(clientKey);
	}

	private Map<String, Object> guestSession(String clientKey) {
		Map<String, Object> result = new LinkedHashMap<>();
		issueGuest(clientKey, result);
		return result;
	}

	private Member issueGuest(String clientKey, Map<String, Object> result) {
		if (!limiter.tryAcquire(clientKey)) throw ApiException.conflict("입장이 너무 많습니다. 잠시 뒤 다시 시도하세요.");
		Member m = new Member();
		m.setPassword(hasher.hash("guest", UUID.randomUUID().toString()));
		m.setRole("USER");
		m.setAccountType("GUEST");
		String base = randomNickname();
		for (int i = 0; i < 5; i++) {
			String nickname = switch (i) {
				case 0 -> base;
				case 1 -> PREFIXES.get(RANDOM.nextInt(PREFIXES.size())) + base;
				default -> base + (1000 + RANDOM.nextInt(9000));
			};
			m.setNickname(nickname);
			try {
				memberDao.insertGuest(m);
			} catch (DuplicateKeyException e) {
				continue;
			}
			result.put("accessToken", jwt.issue(m.getMemberId(), nickname, "USER"));
			result.put("member", Map.of("memberId", m.getMemberId(), "nickname", nickname, "role", "USER", "accountType", "GUEST"));
			return m;
		}
		throw ApiException.conflict("별명을 배정하지 못했어요. 다시 참여해 주세요.");
	}

	private static String randomNickname() {
		return NICKNAMES.get(RANDOM.nextInt(NICKNAMES.size()));
	}

	/** 내 점수 - 마감된 사건마다 AI 판결과 같은 쪽을 고른 횟수와 순위 */
	public Map<String, Object> me(String code, AuthMember viewer) {
		LiveSession s = require(code);
		String name = liveDao.jurorName(s.getSessionId(), viewer.memberId());
		if (name == null) throw ApiException.notFound("참가 기록");
		List<Map<String, Object>> board = liveDao.sharpshooters(s.getSessionId(), maxJurors);
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("name", name);
		m.put("rounds", liveDao.closedRounds(s.getSessionId()));
		m.put("hits", 0);
		m.put("rank", null);
		for (int i = 0; i < board.size(); i++) {
			if (((Number) board.get(i).get("memberId")).longValue() == viewer.memberId()) {
				m.put("hits", ((Number) board.get(i).get("hits")).intValue());
				m.put("rank", i + 1);
			}
		}
		return m;
	}

	// ------------------------------------------------------------ 화면 상태 (누구나 - 공개 사건만 띄움)

	public org.springframework.web.servlet.mvc.method.annotation.SseEmitter stream(String code) {
		LiveSession s = require(code);
		return hub.subscribe(s.getCode(), s.getCaseId());
	}

	public Map<String, Object> snapshot(String code) {
		LiveSession s = require(code);
		long sid = s.getSessionId();
		Map<String, Object> m = new LinkedHashMap<>();
		m.put("code", s.getCode());
		m.put("phase", s.getPhase());
		m.put("jurors", liveDao.jurorCount(sid));
		m.put("listeners", hub.listenerCount(s.getCode()));
		m.put("rounds", liveDao.closedRounds(sid));
		if (failures.containsKey(s.getCode()) && "FAILED".equals(s.getPhase())) m.put("error", failures.get(s.getCode()));
		TrialCase c = s.getCaseId() == null ? null : caseDao.findById(s.getCaseId());
		// 띄운 뒤 당사자가 공개를 거두거나 신고로 가려지면 화면에서도 내립니다.
		if (c != null && (!c.isPublicCase() || c.isBlinded())) c = null;
		if (c != null) {
			Map<String, Object> cm = new LinkedHashMap<>();
			cm.put("caseId", c.getCaseId());
			cm.put("caseNo", c.getCaseNo());
			cm.put("title", c.getTitle());
			cm.put("category", c.getCategory());
			cm.put("summary", c.getSummary());
			cm.put("voteDeadline", c.getVoteDeadline());
			m.put("case", cm);
			m.put("votes", liveDao.liveVotes(sid, c.getCaseId()));
			m.put("opinions", liveDao.recentOpinions(sid, c.getCaseId(), 6));
			if ("REVEALED".equals(s.getPhase())) m.put("result", result(sid, c.getCaseId()));
		}
		// 순위는 투표 중엔 화면에 안 보이니 계산하지 않습니다 (표가 몰릴 때 tick 마다 도는 쿼리를 가볍게).
		if (!List.of("VOTING", "JUDGING").contains(s.getPhase()) && liveDao.closedRounds(sid) > 0) m.put("top", liveDao.sharpshooters(sid, 3));
		return m;
	}

	private Map<String, Object> result(long sessionId, long caseId) {
		Verdict v = verdictDao.find(caseId, 1);
		Map<String, Integer> tally = new LinkedHashMap<>(Map.of("P", 0, "D", 0, "SETTLE", 0));
		for (Map<String, Object> row : liveDao.liveTally(sessionId, caseId)) tally.put((String) row.get("choice"), ((Number) row.get("cnt")).intValue());
		String audience = VerdictService.majority(tally);
		Map<String, Object> r = new LinkedHashMap<>();
		r.put("tally", tally);
		r.put("audience", audience);
		if (v != null) {
			r.put("ruling", v.getRuling());
			r.put("orderText", TextSafety.scrub(v.getOrderText()));
			r.put("matched", audience != null && audience.equals(v.getRuling()));
		}
		return r;
	}

	// ------------------------------------------------------------

	static String displayName(String name) {
		String n = name == null ? "" : name.strip().replaceAll("\\s+", " ");
		if (n.isEmpty()) return randomNickname();
		if (n.codePointCount(0, n.length()) > 12) throw ApiException.badRequest("이름은 12자 이내로 적어 주세요.");
		if (TextSafety.isToxic(n)) throw ApiException.badRequest("다른 이름을 써 주세요.");
		return TextSafety.mask(n);
	}

	static String randomCode() {
		StringBuilder sb = new StringBuilder(6);
		for (int i = 0; i < 6; i++) sb.append(CODE_CHARS.charAt(RANDOM.nextInt(CODE_CHARS.length())));
		return sb.toString();
	}

	private LiveSession require(String code) {
		LiveSession s = code == null ? null : liveDao.findByCode(code.toUpperCase());
		if (s == null) throw ApiException.notFound("라이브 배심");
		return s;
	}

	private LiveSession requireHost(LiveSession s, AuthMember me) {
		if (s == null) throw ApiException.notFound("라이브 배심");
		if (me == null || (s.getHostId() != me.memberId() && !me.isAdmin())) throw ApiException.forbidden("진행자만 할 수 있습니다.");
		return s;
	}

	private static void requireAdmin(AuthMember me) {
		if (me == null || !me.isAdmin()) throw ApiException.forbidden("라이브 배심은 관리자 계정으로 엽니다.");
	}
}
