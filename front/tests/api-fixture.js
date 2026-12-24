// Browser-only contract fixtures. Never imported by application code or used as a runtime fallback.
export const member = {
  memberId: 1,
  nickname: "테스트 사용자",
  email: "test@example.invalid",
  role: "ADMIN",
  elo: 1000,
  createdAt: "2026-12-01T10:00:00",
};
const titles = [
  "함께 산 가전제품, 이사할 때 어떻게 나눌까요?",
  "취소된 여행의 예약금은 누가 부담하나요?",
  "늦은 밤 생활 소음, 어디까지 배려해야 할까요?",
];
const statuses = ["ARGUING", "DELIBERATING", "JUDGING", "RECESS"];
export const publicCases = Array.from({ length: 32 }, (_, i) => ({
  caseId: 100 + i,
  caseNo: `모의2026-${100 + i}`,
  title: `${titles[i % 3]} ${i + 1}`,
  category: ["생활", "돈", "이웃"][i % 3],
  summary:
    "화면 동작 검증을 위한 테스트 사건입니다. 양측의 입장을 정리하고 의견을 나누는 상황을 구성했습니다.",
  type: "PUBLIC",
  status: statuses[i % 4],
  currentRound: 2,
  createdAt: "2026-12-10T10:00:00",
  voteDeadline: "2030-12-12T18:00:00",
  upCount: 12,
  downCount: 2,
  wilsonScore: (i % 9) / 10,
}));
export async function authenticate(page, role = "ADMIN") {
  await page.addInitScript(
    (value) => {
      localStorage.setItem("court.token", "browser-test-token");
      localStorage.setItem("court.member", JSON.stringify(value));
    },
    { ...member, role },
  );
}
export async function installApi(page, overrides = {}) {
  const privateCase = {
    ...publicCases[0],
    caseId: 201,
    caseNo: "모의2026-201",
    title: "테스트 · 공동 구매 물품의 분배",
    type: "PRIVATE",
    status: "CONSULTING",
    currentRound: 0,
    plaintiffId: 1,
    plaintiffNickname: member.nickname,
    defendantId: 2,
    defendantNickname: "테스트 상대방",
    inviteCode: "test-invite",
    responseDeadline: "2030-12-12T18:00:00",
  };
  const state = {
    privateCase,
    empty: false,
    failList: false,
    accepted: false,
    confirmed: false,
    jury: {
      published: false,
      mine: false,
      opponentAgreed: true,
      canChange: true,
    },
    debateStarted: true,
    myVote: null,
    consult401: false,
    messages: [
      {
        role: "USER",
        content: "함께 구매한 물건을 이사하면서 나누려고 합니다.",
      },
      {
        role: "AI",
        content: "구매 당시 비용을 어떻게 나누셨는지 알려주시겠어요?",
      },
    ],
    items: [
      {
        itemType: "FACT",
        slot: "WHEN",
        content: "공동 구매한 물건의 분배에 관해 의견이 다릅니다.",
      },
      {
        itemType: "CLAIM",
        slot: null,
        content: "각자의 구매 비용을 기준으로 정리하고 싶습니다.",
      },
    ],
    checklist: [
      {
        slot: "WHEN",
        label: "언제 일어났나요?",
        content: "이사를 준비하던 중",
      },
      {
        slot: "WHAT",
        label: "어떤 일이 있었나요?",
        content: "공동 구매 물건 분배",
      },
      { slot: "WISH", label: "원하는 해결 방법", content: null },
    ],
    requests: [],
    comments: [],
    /** 작전 회의 중인 내 사건(201) - 테스트에서 상태와 변론을 채웁니다. */
    huddle: null,
    args201: [],
    instruction: undefined,
    ...overrides,
  };
  const verdict = {
    instance: 1,
    ruling: "SETTLE",
    orderText:
      "양측은 각자의 구매 비용과 사용 기간을 확인하고 분배 기준을 협의할 것을 권고합니다.",
    reasons: [
      {
        issue: "공동 구매 비용의 확인",
        judgment:
          "양측이 제출한 진술을 비교했습니다. 분담한 비용에 관한 구체적인 확인이 필요합니다.",
      },
      {
        issue: "합리적인 해결 방법",
        judgment:
          "상대방의 입장을 확인하고 합의 가능한 분배 기준을 함께 정하는 것이 적절합니다.",
      },
    ],
    penalty: "구매 내역을 함께 확인하고 합의한 내용을 기록하세요.",
    jury: state.verdictJury || { P: 3, D: 2, SETTLE: 8, result: "SETTLE" },
    isMatched: true,
    citedLaws: state.citedLaws || [],
    citedPrecedents: ["모의2026-90"],
    publicStats: [],
    createdAt: "2026-12-11T11:00:00",
  };
  await page.route(
    (url) => url.pathname.startsWith("/api/"),
    async (route) => {
      const req = route.request(),
        url = new URL(req.url()),
        path = url.pathname.replace(/^\/api/, ""),
        method = req.method();
      const body = req.postDataJSON?.() || null;
      state.requests.push({
        path,
        method,
        body,
        query: Object.fromEntries(url.searchParams),
      });
      const json = (value, status = 200) =>
        route.fulfill({
          status,
          contentType: "application/json",
          body: JSON.stringify(value),
        });
      const accessResult = (side = "P") => ({
        accessToken: "browser-test-token",
        member: { ...member, accountType: "GUEST", role: "USER", email: null },
        case: state.privateCase,
        access: {
          entryNumber: side === "P" ? "1234567890" : "9876543210",
          caseId: 201,
          side,
          type: state.privateCase.type,
        },
      });
      if (path === "/access/me") return json(accessResult().access);
      if (path === "/legal/status")
        return json({ documents: 0, laws: [], embeddingAvailable: false });
      if (path === "/legal/search")
        return json({
          items: state.lawMatches || [],
          source: "국가법령정보센터",
        });
      if (path === "/access/login") return json(accessResult());
      if (path === "/access/cases") {
        Object.assign(state.privateCase, {
          title: body.title,
          category: body.category,
          summary: body.summary,
          status: "FILED",
          defendantId: null,
          defendantNickname: null,
        });
        return json(accessResult(), 201);
      }
      if (path === "/access/consultations") {
        Object.assign(state.privateCase, body, {
          type: "CONSULT",
          status: "CONSULTING",
          defendantId: null,
          inviteCode: null,
          responseDeadline: null,
          caseNo: "상담2026-201",
        });
        delete state.privateCase.pin;
        state.messages = [];
        state.checklist = [];
        return json(accessResult(), 201);
      }
      if (path === "/access/invites/test-invite") {
        state.accepted = true;
        state.privateCase.defendantId = 2;
        return json(accessResult("D"), 201);
      }
      if (path === "/auth/login")
        return json({ accessToken: "browser-test-token", member });
      if (path === "/auth/logout") return json({ ok: true });
      if (path === "/members" && method === "POST") return json(member, 201);
      if (path === "/members/me")
        return json(
          method === "GET"
            ? {
                member,
                cases: [
                  state.privateCase,
                  { ...publicCases[0], caseId: 301, status: "SENTENCED" },
                ],
                jury: { total: 10, matched: 7 },
                record: { win: 1, lose: 0, settle: 1 },
                eloHistory: [
                  {
                    caseId: 301,
                    title: "테스트 판결 기록",
                    beforeElo: 990,
                    afterElo: 1000,
                    createdAt: "2026-12-11T10:00:00",
                  },
                ],
              }
            : member,
        );
      if (path === "/cases" && method === "POST") {
        Object.assign(state.privateCase, body, { status: "FILED" });
        return json(state.privateCase, 201);
      }
      if (path === "/cases") {
        if (state.failList) return json({ message: "테스트 연결 오류" }, 503);
        let items = state.empty
          ? []
          : [
              ...(state.activeCases ?? publicCases),
              state.privateCase,
              { ...publicCases[0], caseId: 301, status: "SENTENCED" },
            ];
        const filter = url.searchParams.get("status");
        if (filter === "ACTIVE" || filter === "ENDED")
          items = items.filter(
            (c) =>
              ["SENTENCED", "CLOSED"].includes(c.status) ===
              (filter === "ENDED"),
          );
        else if (filter) items = items.filter((c) => c.status === filter);
        for (const key of ["type", "category"])
          if (url.searchParams.get(key))
            items = items.filter((c) => c[key] === url.searchParams.get(key));
        if (url.searchParams.get("q"))
          items = items.filter((c) =>
            c.title.includes(url.searchParams.get("q")),
          );
        const priority = (c) => {
          if (url.searchParams.get("sort") !== "activeFirst") return 0;
          if (
            c.status === "DELIBERATING" &&
            Date.parse(c.voteDeadline) > Date.now()
          )
            return 0;
          return ["SENTENCED", "CLOSED"].includes(c.status) ? 2 : 1;
        };
        items.sort(
          (a, b) =>
            priority(a) - priority(b) ||
            (url.searchParams.get("sort") === "popular"
              ? b.wilsonScore - a.wilsonScore
              : 0) ||
            b.caseId - a.caseId,
        );
        const size = Number(url.searchParams.get("size") || 12),
          number = Number(url.searchParams.get("page") || 1);
        return json({
          items: items.slice((number - 1) * size, number * size),
          total: items.length,
          size,
          page: number,
        });
      }
      if (path === "/invites/test-invite")
        return json({ ...state.privateCase, accepted: state.accepted });
      if (path === "/invites/test-invite/accept") {
        state.accepted = true;
        return json(state.privateCase);
      }
      const match = path.match(/^\/cases\/(\d+)(.*)$/);
      if (match) {
        const id = Number(match[1]),
          action = match[2],
          c =
            id === 201
              ? state.privateCase
              : id === 301
                ? { ...publicCases[0], caseId: 301, status: "SENTENCED" }
                : publicCases.find((x) => x.caseId === id);
        if (!c) return json({ message: "사건을 찾을 수 없습니다." }, 404);
        if (action === "/jury-state")
          return json({
            ...c,
            voteDeadline: state.voteDeadline || c.voteDeadline,
            opinions: state.myVote
              ? [{ ...state.myVote, memberId: member.memberId }]
              : [],
          });
        if (action === "/comments/stream")
          return route.fulfill({ status: 204 });
        if (action === "/my-jury")
          return json({
            voted: true,
            choice: "SETTLE",
            juryResult: "SETTLE",
            aiRuling: "SETTLE",
            matched: true,
            difficulty: 1780,
            settled: true,
            elo: 1622,
            votes: 4,
            minVotes: 3,
            beforeElo: 1603,
            afterElo: 1622,
            delta: 19,
            rankBefore: 6,
            rankAfter: 3,
            jurors: 12,
          });
        if (action === "/lifecycle")
          return json({
            available: id === 201,
            status: c.status,
            consultationOnly: c.type === "CONSULT",
            canDelete:
              !c.defendantId && !["CLOSED", "SENTENCED"].includes(c.status),
            canRequestClose:
              !!c.defendantId && !["CLOSED", "SENTENCED"].includes(c.status),
            canFinishConsultation:
              c.type === "CONSULT" && c.status === "CONSULTING",
            requestId: null,
          });
        if (action === "/consult/complete") {
          c.status = "CLOSED";
          return json({
            available: true,
            status: "CLOSED",
            consultationOnly: true,
          });
        }
        if (action === "")
          return json({
            case: state.voteDeadline
              ? { ...c, voteDeadline: state.voteDeadline }
              : c,
            mySide: id === 201 ? "P" : null,
            jury: id === 201 ? state.jury : undefined,
            statements: [
              {
                side: "P",
                confirmed: state.confirmed || id !== 201,
                lines: [
                  "공동으로 구매한 물건입니다.",
                  "비용을 절반씩 부담했습니다.",
                ],
              },
              {
                side: "D",
                confirmed: true,
                lines: ["서로 사용한 기간이 다릅니다."],
              },
            ],
            arguments:
              id === 201
                ? state.args201
                : (state.arguments ?? [
                    {
                      round: 1,
                      side: "P",
                      summary:
                        "구매 비용을 확인해야 합니다.\n민법 제613조에 따라 빌린 물건은 돌려줘야 합니다.",
                      content:
                        "원고 측의 전체 변론 기록입니다. [사실1] 민법 제613조를 봅니다.",
                      grounds: [
                        {
                          type: "LAW",
                          ref: "민법 제613조",
                          title: "차용물의 반환시기",
                          url: "https://www.law.go.kr/법령/민법/제613조",
                          plain: "빌린 물건은 약속한 때에 돌려줘야 합니다.",
                        },
                      ],
                    },
                    {
                      round: 1,
                      side: "D",
                      summary: "실제 사용한 기간도 고려해야 합니다.",
                      content: "피고 측의 전체 변론 기록입니다.",
                    },
                  ]),
            myVote: state.myVote,
            canVote:
              id !== 201 &&
              c.status === "DELIBERATING" &&
              !!req.headers().authorization,
            verdicts: id === 301 ? [verdict] : [],
            myReaction: null,
            huddle: id === 201 ? state.huddle : undefined,
          });
        if (action === "/huddle")
          return json({
            round: 1,
            read: "상대는 사용 기간을 내세우고 있어요.",
            options: [
              {
                title: "비용 영수증 강조",
                order: "비용을 반씩 낸 점을 강조해 주세요.",
              },
              {
                title: "약속 강조",
                order: "나누기로 약속한 점을 강조해 주세요.",
              },
              {
                title: "사용 기간 반박",
                order: "사용 기간은 상관없다고 반박해 주세요.",
              },
            ],
            question: "비용을 나눈 기록이 있나요?",
          });
        if (action === "/arguments/instruction") {
          state.instruction = body.instruction;
          state.huddle = { ...state.huddle, ready: true };
          return json({
            ok: true,
            round: 1,
            waiting: true,
            opensAt: "2030-12-12T18:00:00",
          });
        }
        if (action === "/defender") {
          c.status = "ARGUING";
          return json({ ok: true, debateStarted: true });
        }
        if (action === "/consult") {
          if (method === "GET")
            return json({
              case: c,
              side: "P",
              confirmed: state.confirmed,
              messages: state.messages,
              checklist: state.checklist,
            });
          if (state.consult401)
            return json({ message: "로그인이 만료되었습니다." }, 401);
          state.messages.push(
            { role: "USER", content: body.message },
            {
              role: "AI",
              content: "확인했습니다. 당시 합의한 내용을 함께 정리해볼게요.",
            },
          );
          return route.fulfill({
            status: 200,
            contentType: "text/event-stream",
            body:
              "event:token\ndata:확인했습니다.\n\nevent:token\ndata: 당시 합의한 내용을 함께 정리해볼게요.\n\nevent:done\ndata:" +
              JSON.stringify({
                checklist: state.checklist,
                laws: [
                  {
                    ref: "민법 제613조",
                    title: "차용물의 반환시기",
                    plain: "사용대차 - 빌려 쓴 물건 그대로 돌려주기",
                    url: "https://www.law.go.kr/법령/민법/제613조",
                  },
                ],
              }) +
              "\n\n",
          });
        }
        if (action === "/statement/confirm") {
          state.confirmed = true;
          state.jury.mine = body.openToJury;
          if (state.debateStarted) c.status = "ARGUING";
          return json({ debateStarted: state.debateStarted });
        }
        if (action === "/statement") {
          if (method === "PUT") state.items = body.items;
          return json(
            method === "GET"
              ? {
                  case: c,
                  side: "P",
                  statement: { items: state.items, confirmed: state.confirmed },
                  otherConfirmed: true,
                  opponentAgreed: state.jury.opponentAgreed,
                }
              : { items: state.items, confirmed: state.confirmed },
          );
        }
        if (action === "/jury") {
          state.jury.mine = body.open;
          // 투표가 열린 뒤 거두면 서버는 다시 바꿀 수 없는 비공개로 답합니다.
          if (state.jury.published && !body.open)
            Object.assign(state.jury, { published: false, canChange: false });
          return json(state.jury);
        }
        if (action === "/votes/close") {
          const delay =
            url.searchParams.get("lastMinute") === "true" ? 60000 : 0;
          c.voteDeadline = new Date(Date.now() + delay).toISOString();
          return json({ voteDeadline: c.voteDeadline });
        }
        if (action === "/votes") {
          if (method === "POST") {
            state.myVote = { ...body, voteId: 1 };
            return json(state.myVote, 201);
          }
          return json(
            state.myVote
              ? [{ ...state.myVote, nickname: member.nickname, memberId: 1 }]
              : [],
          );
        }
        if (action === "/verdict")
          return json({
            case: {
              ...c,
              status: "SENTENCED",
              type: state.verdictType || c.type,
            },
            verdicts: [verdict],
            appeal: null,
          });
        if (action === "/like") return json({ up: 13, down: 2 });
        if (action.startsWith("/arguments/") || action === "/appeal")
          return json({ ok: true });
      }
      if (
        /^\/(cases\/\d+\/jurors|boards\/\d+\/commenters)$/.test(path) &&
        method === "POST"
      )
        return json(
          {
            accessToken: "test-juror-token",
            member: {
              memberId: 87,
              nickname: "라면물조절사",
              accountType: "GUEST",
              role: "USER",
            },
          },
          201,
        );
      if (path === "/comments") {
        if (method === "POST") {
          state.comments.push({
            ...body,
            commentId: state.comments.length + 1,
            nickname: member.nickname,
            memberId: 1,
            createdAt: new Date().toISOString(),
          });
          return json(state.comments[0], 201);
        }
        return json(state.comments);
      }
      if (path.startsWith("/comments/") && method === "DELETE") {
        state.comments = [];
        return json({ ok: true });
      }
      if (path === "/reports") return json({ ok: true });
      if (path === "/reports/weekly")
        return json([
          {
            reportId: 1,
            weekStart: "2026-12-07",
            caseCount: 3,
            overview: "테스트용 주간 모의재판 요약입니다.",
            createdAt: "2026-12-11",
          },
        ]);
      if (path === "/precedents")
        return json([
          {
            ...publicCases[0],
            caseId: 301,
            ruling: "SETTLE",
            juryResult: "SETTLE",
            orderText: verdict.orderText,
            similarity: 0.65,
          },
        ]);
      if (path === "/rankings/cases") return json(publicCases.slice(0, 3));
      if (path === "/rankings/jurors") return json([member]);
      if (path === "/rankings/me")
        return json({
          ...member,
          elo: member.elo ?? 1500,
          votes: 4,
          settled: 3,
          hits: 2,
          weekDelta: 12,
          rank: 3,
          jurors: 12,
          minVotes: 3,
        });
      if (path === "/stats/match-rate")
        return json({
          overall: { matched: 6, total: 10 },
          byCategory: [{ category: "생활", rate: 0.6, matched: 6, total: 10 }],
        });
      if (/^\/(notices|boards|qna)(\/\d+)?$/.test(path)) {
        const post = {
          id: 1,
          qnaId: 1,
          memberId: 1,
          nickname: member.nickname,
          title: "테스트 · 서비스 이용 안내",
          content: "화면 검증을 위한 게시글 본문입니다.",
          createdAt: "2026-12-11",
          status: "WAITING",
          pinned: false,
        };
        return json(
          /\d$/.test(path) || method === "POST"
            ? { ...post, ...body }
            : { items: [post], total: 1, page: 1, size: 10 },
        );
      }
      if (path === "/admin/dashboard")
        return json({
          members: 10,
          casesByStatus: [{ status: "ARGUING", cnt: 3 }],
          llm: {
            calls: 10,
            failureRate: 0,
            byAgent: [
              { agent: "judge", calls: 2, failures: 0, avgLatency: 500 },
            ],
          },
          aiConnected: true,
          batchLogs: [],
        });
      if (path === "/admin/batch/jobs")
        return json(["todayCaseJob", "verdictJob"]);
      if (path === "/admin/news" || path === "/admin/reports") return json([]);
      if (path.startsWith("/admin/") || path.startsWith("/votes/"))
        return json({ ok: true });
      return json({ message: `Unhandled test API: ${method} ${path}` }, 501);
    },
  );
  return state;
}
export async function settle(page) {
  await page.locator("main h1, main h3").first().waitFor({ state: "visible" });
  await page.waitForFunction(
    () => !document.querySelector(".route-enter-active,.route-leave-active"),
  );
  await page.evaluate(async () => {
    await document.fonts.ready;
    await Promise.all(
      document
        .getAnimations()
        .filter((a) => Number.isFinite(a.effect.getTiming().iterations))
        .map((a) => a.finished.catch(() => {})),
    );
    await Promise.all(
      [...document.images].map((i) => i.decode().catch(() => {})),
    );
  });
}
