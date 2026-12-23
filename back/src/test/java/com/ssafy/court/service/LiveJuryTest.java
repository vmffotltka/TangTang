package com.ssafy.court.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;

import org.junit.jupiter.api.Test;

import com.ssafy.court.auth.AuthMember;
import com.ssafy.court.auth.JwtProvider;
import com.ssafy.court.common.ApiException;
import com.ssafy.court.dao.BoardDao;
import com.ssafy.court.dao.CaseDao;
import com.ssafy.court.dao.LiveDao;
import com.ssafy.court.dao.MemberDao;
import com.ssafy.court.dao.VerdictDao;
import com.ssafy.court.domain.LiveSession;
import com.ssafy.court.domain.Member;
import com.ssafy.court.domain.Post;
import com.ssafy.court.domain.TrialCase;

/** 라이브 배심 - 입장 제한, 전송 묶음, 진행 순서 규칙 */
class LiveJuryTest {

	private static final AuthMember ADMIN = new AuthMember(1, "관리자", "ADMIN");
	private static final AuthMember USER = new AuthMember(2, "청중", "USER");

	private final MemberDao members = mock(MemberDao.class);
	private final LiveDao live = mock(LiveDao.class);
	private final BoardDao boards = mock(BoardDao.class);
	private final CaseDao cases = mock(CaseDao.class);
	private final VerdictService verdicts = mock(VerdictService.class);
	private final RankingService ranking = mock(RankingService.class);
	private final LiveHub hub = mock(LiveHub.class);

	private LiveJuryService service(int maxJurors) {
		return new LiveJuryService(live, cases, boards, members, mock(VerdictDao.class), verdicts, ranking, hub,
				new LiveJoinLimiter(120), mock(JwtProvider.class), Runnable::run, maxJurors, 30);
	}

	private LiveSession session(String phase, Long caseId) {
		LiveSession s = new LiveSession();
		s.setSessionId(7L);
		s.setCode("ABC234");
		s.setHostId(1L);
		s.setPhase(phase);
		s.setCaseId(caseId);
		when(live.findByCode("ABC234")).thenReturn(s);
		when(live.lockByCode("ABC234")).thenReturn(s);
		return s;
	}

	private TrialCase trial(String status) {
		TrialCase c = new TrialCase();
		c.setCaseId(9L);
		c.setStatus(status);
		c.setType("PUBLIC");
		c.setVoteDeadline(LocalDateTime.now().plusMinutes(5));
		when(cases.lockById(9L)).thenReturn(c);
		when(cases.findById(9L)).thenReturn(c);
		when(cases.findAccess(9L)).thenReturn(c);
		return c;
	}

	@Test
	void joinLimiterSlidesPerMinute() {
		LiveJoinLimiter limiter = new LiveJoinLimiter(3);
		long t = 1_000_000;
		assertThat(limiter.tryAcquire("10.0.0.1", t)).isTrue();
		assertThat(limiter.tryAcquire("10.0.0.1", t + 1)).isTrue();
		assertThat(limiter.tryAcquire("10.0.0.1", t + 2)).isTrue();
		assertThat(limiter.tryAcquire("10.0.0.1", t + 3)).isFalse();
		assertThat(limiter.tryAcquire("10.0.0.2", t + 3)).isTrue(); // 다른 IP 는 따로
		assertThat(limiter.tryAcquire("10.0.0.1", t + 60_001)).isTrue(); // 1분 지나면 다시
	}

	@Test
	void manyVotesInOneTickBuildTheStateOnce() {
		LiveHub real = new LiveHub(60_000, 10); // tick 은 직접 부름
		AtomicInteger built = new AtomicInteger();
		real.source(code -> {
			built.incrementAndGet();
			return Map.of("code", code);
		});
		real.subscribe("ABC234", 9L);
		int afterSubscribe = built.get();
		for (int i = 0; i < 200; i++) real.onVote(new VoteService.VoteCast(9L));
		real.onVote(new VoteService.VoteCast(10L)); // 다른 사건 표는 상관없음
		real.flush();
		assertThat(built.get() - afterSubscribe).isEqualTo(1); // 표 200개 → 상태 1번
		real.flush();
		assertThat(built.get() - afterSubscribe).isEqualTo(1); // 바뀐 게 없으면 안 보냄
		real.stop();
	}

	@Test
	void thirtyViewersShareOneCommentReadPerChange() {
		LiveHub comments = new LiveHub(60_000, 30);
		AtomicInteger reads = new AtomicInteger();
		comments.source(code -> Map.of("revision", reads.incrementAndGet()));
		try {
			for (int i = 0; i < 30; i++) comments.subscribeShared("1");
			comments.flush();
			comments.flush();
			assertThat(reads.get()).isEqualTo(1);
			for (int i = 0; i < 30; i++) comments.touch("1");
			comments.touch("2");
			comments.flush();
			assertThat(reads.get()).isEqualTo(2);
		} finally {
			comments.stop();
		}
	}

	@Test
	void onlyAdminsHost() {
		assertThatThrownBy(() -> service(500).create(USER)).isInstanceOf(ApiException.class);
		session("LOBBY", null);
		assertThatThrownBy(() -> service(500).open("ABC234", USER, 9L)).isInstanceOf(ApiException.class);
	}

	@Test
	void opensOnlyDeliberatingPublicCasesOncePerSession() {
		session("LOBBY", null);
		trial("ARGUING");
		assertThatThrownBy(() -> service(500).open("ABC234", ADMIN, 9L)).hasMessageContaining("심리 중");

		trial("DELIBERATING");
		when(live.roundCount(7L, 9L)).thenReturn(1);
		assertThatThrownBy(() -> service(500).open("ABC234", ADMIN, 9L)).hasMessageContaining("이미 띄운");

		when(live.roundCount(7L, 9L)).thenReturn(0);
		service(500).open("ABC234", ADMIN, 9L);
		verify(live).open(7L, 9L);
		verify(cases).updateVoteDeadline(eq(9L), any()); // 5분 남은 마감을 30분으로 늘림
		verify(hub).watch("ABC234", 9L);
	}

	@Test
	void cannotSwitchCasesWhileVoting() {
		session("VOTING", 9L);
		assertThatThrownBy(() -> service(500).open("ABC234", ADMIN, 9L)).hasMessageContaining("먼저 마감");
	}

	@Test
	void closingJudgesOnceSettlesEloAndReveals() {
		session("VOTING", 9L);
		TrialCase c = trial("DELIBERATING");
		when(live.transition(7L, "VOTING", "JUDGING")).thenReturn(1);
		when(verdicts.judge(9L)).then(inv -> {
			c.setStatus("SENTENCED");
			return null;
		});
		service(500).close("ABC234", ADMIN);
		verify(cases).updateVoteDeadline(eq(9L), any());
		verify(live).closeRound(7L, 9L);
		verify(verdicts).judge(9L);
		verify(ranking).settleElo(c);
		verify(live).transition(7L, "JUDGING", "REVEALED");
	}

	@Test
	void secondCloseIsRejected() {
		session("VOTING", 9L);
		when(live.transition(7L, "VOTING", "JUDGING")).thenReturn(0); // 다른 요청이 먼저 바꿈
		assertThatThrownBy(() -> service(500).close("ABC234", ADMIN)).hasMessageContaining("이미 마감");
		verify(verdicts, never()).judge(anyLong());
	}

	@Test
	void failedJudgementCanBeRetried() {
		session("VOTING", 9L);
		trial("DELIBERATING");
		when(live.transition(7L, "VOTING", "JUDGING")).thenReturn(1);
		when(verdicts.judge(9L)).thenThrow(new RuntimeException("AI 오류"));
		service(500).close("ABC234", ADMIN);
		verify(live).transition(7L, "JUDGING", "FAILED");
		verify(ranking, never()).settleElo(any());
	}

	@Test
	void alreadySettledCasesAreNotSettledTwice() {
		session("VOTING", 9L);
		trial("SENTENCED"); // 판결 확정 Job 이 먼저 판결함
		when(live.transition(7L, "VOTING", "JUDGING")).thenReturn(1);
		when(live.eloRows(9L)).thenReturn(4);
		service(500).close("ABC234", ADMIN);
		verify(verdicts, never()).judge(anyLong());
		verify(ranking, never()).settleElo(any());
		verify(live).transition(7L, "JUDGING", "REVEALED");
	}

	@Test
	void caseTakenPrivateDisappearsFromTheScreen() {
		session("VOTING", 9L);
		TrialCase c = trial("DELIBERATING");
		assertThat(service(500).snapshot("ABC234")).containsKey("case");
		c.setType("PRIVATE"); // 당사자가 공개 동의를 거둠
		assertThat(service(500).snapshot("ABC234")).doesNotContainKey("case");
	}

	@Test
	void fullJuryIsRefused() {
		session("VOTING", 9L);
		when(live.jurorCount(7L)).thenReturn(500);
		assertThatThrownBy(() -> service(500).join("abc234", "민지", null, "10.0.0.1")).hasMessageContaining("가득");
	}

	@Test
	void onlyVisibleBoardsAcceptNewCommenters() {
		LiveJuryService service = service(500);
		assertThatThrownBy(() -> service.joinBoard(1L, null, "ip")).isInstanceOf(ApiException.class);
		Post post = new Post();
		post.setBlinded(true);
		when(boards.findById(1L)).thenReturn(post);
		assertThatThrownBy(() -> service.joinBoard(1L, null, "ip")).isInstanceOf(ApiException.class);
		post.setBlinded(false);
		assertThatThrownBy(() -> service.joinBoard(1L, USER, "ip")).isInstanceOf(ApiException.class);
		verify(members, never()).insertGuest(any());
		when(members.insertGuest(any())).thenAnswer(call -> {
			Member m = call.getArgument(0);
			m.setMemberId(42L);
			return 1;
		});
		assertThat(service.joinBoard(1L, null, "ip")).containsOnlyKeys("accessToken", "member");
	}

	@org.junit.jupiter.params.ParameterizedTest
	@org.junit.jupiter.params.provider.ValueSource(strings = {"DELIBERATING", "JUDGING", "RECESS", "SENTENCED"})
	void publicTrialAcceptsGuestsForCommentsAfterVoting(String status) {
		TrialCase c = trial(status);
		c.setVoteDeadline(LocalDateTime.now().minusMinutes(1));
		when(members.insertGuest(any())).thenAnswer(call -> {
			Member m = call.getArgument(0);
			assertThat(m.getEmail()).isNull();
			assertThat(m.getPassword()).isEqualTo("!");
			m.setMemberId(42L);
			return 1;
		});
		assertThat(service(500).joinCase(9L, null, "ip")).containsOnlyKeys("accessToken", "member");
	}

	@Test
	void privateHiddenAndClosedTrialsRejectNewGuests() {
		LiveJuryService service = service(500);
		TrialCase c = trial("DELIBERATING");
		assertThatThrownBy(() -> service.joinCase(9L, USER, "ip")).isInstanceOf(ApiException.class);
		c.setType("PRIVATE");
		assertThatThrownBy(() -> service.joinCase(9L, null, "ip")).isInstanceOf(ApiException.class);
		c.setType("PUBLIC");
		c.setBlinded(true);
		assertThatThrownBy(() -> service.joinCase(9L, null, "ip")).isInstanceOf(ApiException.class);
		c.setBlinded(false);
		c.setStatus("CLOSED");
		assertThatThrownBy(() -> service.joinCase(9L, null, "ip")).isInstanceOf(ApiException.class);
		verify(members, never()).insertGuest(any());
	}

	@Test
	void duplicateNicknameIsRetriedWithoutExposingCredentials() {
		trial("DELIBERATING");
		when(members.insertGuest(any())).thenThrow(new org.springframework.dao.DuplicateKeyException("nickname")).thenAnswer(call -> {
			Member m = call.getArgument(0);
			m.setMemberId(42L);
			return 1;
		});
		var result = service(500).joinCase(9L, null, "ip");
		assertThat(result).containsOnlyKeys("accessToken", "member");
		Map<?, ?> member = (Map<?, ?>) result.get("member");
		assertThat(member.get("nickname").toString()).matches("[가-힣0-9]{2,12}");
		assertThat(member.get("accountType")).isEqualTo("GUEST");
		assertThat(member.get("password")).isNull();
	}

	@Test
	void displayNamesAreCheckedAndMasked() {
		assertThat(LiveJuryService.displayName("  ")).matches("[가-힣0-9]{2,12}");
		assertThat(LiveJuryService.displayName("김민지 씨")).isEqualTo("김OO 씨");
		assertThatThrownBy(() -> LiveJuryService.displayName("열세글자가넘는아주긴이름입니다")).isInstanceOf(ApiException.class);
		assertThat(LiveJuryService.randomCode()).matches("[A-HJ-NP-Z2-9]{6}");
	}
}
