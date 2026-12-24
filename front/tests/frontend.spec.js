import { test, expect } from "@playwright/test";
import {
  authenticate,
  installApi,
  settle,
  publicCases,
} from "./api-fixture.js";
import { mkdir } from "node:fs/promises";
const shotDir = "../docs/upgrade/screenshots";
test("home: three real-contract public cards, more navigation and no participant discovery", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/");
  await expect(page.locator("#public-cases .case-card")).toHaveCount(3);
  await expect(
    page
      .locator("#public-cases")
      .getByRole("heading", { name: "최근 공개 재판" }),
  ).toBeVisible();
  await expect(
    page.locator("#public-cases .case-card").first(),
  ).toHaveAttribute("href", "/cases/129");
  expect(
    await page.locator("#public-cases .status-badge").allTextContents(),
  ).toEqual(["진행 중", "진행 중", "진행 중"]);
  await expect(page.locator("#public-cases")).not.toContainText(
    "테스트 · 공동",
  );
  expect(
    state.requests
      .filter((r) => r.path === "/cases")
      .every((r) => r.query.type === "PUBLIC"),
  ).toBeTruthy();
  await settle(page);
  await mkdir(shotDir, { recursive: true });
  await page.screenshot({ path: `${shotDir}/home-desktop-fixture.png` });
  await page
    .locator("#public-cases")
    .getByRole("link", { name: "더보기" })
    .click();
  await expect(page).toHaveURL("/cases");
  await expect(page.locator(".case-card")).toHaveCount(12);
});
test("home refreshes a newly published trial when returning to the tab", async ({
  page,
}) => {
  const state = await installApi(page, { empty: true });
  await page.goto("/");
  await expect(page.getByText("아직 공개된 재판이 없습니다")).toBeVisible();
  state.empty = false;
  await page.evaluate(() =>
    document.dispatchEvent(new Event("visibilitychange")),
  );
  await expect(
    page.locator("#public-cases .case-card").first(),
  ).toHaveAttribute("href", "/cases/129");
});
test("public list includes recent verdicts and filters ongoing cases without duplicates", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/cases");
  await expect(page.locator(".case-card").first()).toHaveAttribute(
    "href",
    "/cases/301/verdict",
  );
  await page.getByRole("button", { name: "진행 중", exact: true }).click();
  await expect(page.locator(".case-card").first()).toHaveAttribute(
    "href",
    "/cases/131",
  );
  await expect(page.locator(".case-card")).toHaveCount(12);
  expect(
    state.requests.filter((r) => r.path === "/cases" && r.query.status),
  ).toHaveLength(1);
  const first = await page
    .locator(".case-card")
    .evaluateAll((items) => items.map((i) => i.getAttribute("href")));
  await page.getByRole("button", { name: "다음", exact: true }).click();
  await expect(page).toHaveURL(/page=2/);
  await expect(page.locator(".case-card").first()).toHaveAttribute(
    "href",
    "/cases/119",
  );
  await expect(page.locator(".case-card")).toHaveCount(12);
  const second = await page
    .locator(".case-card")
    .evaluateAll((items) => items.map((i) => i.getAttribute("href")));
  expect(new Set([...first, ...second]).size).toBe(24);
  await page.getByLabel("정렬").selectOption("popular");
  await expect(page).not.toHaveURL(/page=2/);
  await expect(page.locator(".case-card")).toHaveCount(12);
  const expected = [...publicCases].sort(
    (a, b) => b.wilsonScore - a.wilsonScore || b.caseId - a.caseId,
  )[0];
  await expect(page.locator(".case-card").first()).toHaveAttribute(
    "href",
    `/cases/${expected.caseId}`,
  );
});
test("empty and failure states are distinct and retry recovers", async ({
  page,
}) => {
  const state = await installApi(page, { empty: true });
  await page.goto("/");
  await expect(page.getByText("아직 공개된 재판이 없습니다")).toBeVisible();
  state.empty = false;
  state.failList = true;
  await page.reload();
  await expect(page.getByText("테스트 연결 오류")).toBeVisible();
  state.failList = false;
  await page.getByRole("button", { name: "다시 시도", exact: true }).click();
  await expect(page.locator("#public-cases .case-card")).toHaveCount(3);
});
test("home scene takes turns speaking and stays still with reduced motion", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/");
  const scene = page.locator(".hero-court");
  await expect(scene).toHaveAttribute("data-who", "P");
  await expect(scene).toHaveAttribute("data-who", "D");
  await expect(scene).toHaveAttribute("data-who", "J");
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.reload();
  await expect(scene).toHaveAttribute("data-who", "P");
  await page.waitForTimeout(3600);
  await expect(scene).toHaveAttribute("data-who", "P");
});
test("invite joins without email and accepted invite links to number entry", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/invite/test-invite");
  await expect(page.getByLabel("이메일")).toHaveCount(0);
  await expect(page.getByLabel("비밀번호 확인")).toHaveCount(0);
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page
    .getByRole("button", { name: "참여하고 AI 변호사 선임하기" })
    .click();
  await expect(page).toHaveURL("/cases/201/room");
  expect(state.accepted).toBeTruthy();
  await page.goto("/invite/test-invite");
  await expect(
    page.getByText("참여가 완료된 초대입니다.", { exact: false }),
  ).toBeVisible();
  await page
    .locator(".invitation-body")
    .getByRole("link", { name: "내 재판 입장" })
    .click();
  await expect(page).toHaveURL("/enter");
});
test("create case leads to room with actual invite URL and resume navigation", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/cases/new");
  await page.getByRole("button", { name: "생활", exact: true }).click();
  await expect(page.getByRole("button", { name: "다음" })).toBeDisabled();
  await page
    .getByLabel("무슨 일이 있었나요?")
    .fill("함께 구매한 물건을 어떻게 나눌지 의견이 다릅니다.");
  await page.getByRole("button", { name: "다음" }).click();
  await page.getByLabel("사건 제목").fill("테스트 · 새 사건 접수");
  await page.getByRole("button", { name: "이전" }).click();
  await expect(page.getByLabel("무슨 일이 있었나요?")).toHaveValue(/함께 구매/);
  await page.getByRole("button", { name: "다음" }).click();
  await page.getByRole("button", { name: "다음" }).click();
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page.getByLabel("비밀번호 확인", { exact: true }).fill("0042");
  await page.getByRole("button", { name: "사건 접수하기" }).click();
  await expect(page).toHaveURL("/cases/201/room");
  await expect(page.getByLabel("초대 링크", { exact: true })).toHaveValue(
    new URL("/invite/test-invite", page.url()).href,
  );
  expect(
    state.requests.find(
      (r) => r.path === "/access/cases" && r.method === "POST",
    ).body.title,
  ).toBe("테스트 · 새 사건 접수");
  await page.goto("/my-cases");
  await page.getByRole("link", { name: /테스트 · 새 사건 접수/ }).click();
  await expect(page).toHaveURL("/cases/201/room");
});
test("lawyer reply renders lists and bold without markdown symbols or raw tags", async ({
  page,
}) => {
  await authenticate(page);
  await installApi(page, {
    messages: [
      { role: "USER", content: "이직하고 싶어요." },
      {
        role: "AI",
        content:
          "고려할 사항은 다음과 같습니다:\n\n1. **업계 이해**: 트렌드를 파악하세요.\n\n2. **역량 개발**: 교육을 받으세요.\n\n- 관계: 입사 동기\n\n궁금한 점이 있으신가요? <b>태그</b>",
      },
    ],
  });
  await page.goto("/cases/201/consult");
  const reply = page.locator(".from-counsel .message-text").first();
  await expect(reply.locator("ol > li")).toHaveCount(2);
  await expect(reply.locator("ul > li")).toHaveText("관계: 입사 동기");
  await expect(reply.locator("strong").first()).toHaveText("업계 이해");
  await expect(reply).not.toContainText("**");
  await expect(reply).toContainText("<b>태그</b>");
  await expect(reply.locator("b")).toHaveCount(0);
});
test("lawyer chat respects IME, renders SSE and creates a statement", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page);
  await page.goto("/cases/201/consult");
  const input = page.getByRole("textbox", { name: "상담 메시지" });
  await input.fill("비용은 절반씩 부담했습니다.");
  await input.dispatchEvent("keydown", {
    key: "Enter",
    code: "Enter",
    isComposing: true,
  });
  expect(
    state.requests.filter(
      (r) => r.method === "POST" && r.path.endsWith("/consult"),
    ),
  ).toHaveLength(0);
  await page.getByRole("button", { name: "메시지 보내기" }).click();
  await expect(
    page.getByText("확인했습니다. 당시 합의한 내용을 함께 정리해볼게요."),
  ).toBeVisible();
  await expect(
    page.getByRole("button", { name: "메시지 보내기" }),
  ).toBeDisabled();
  await page.getByRole("button", { name: "진술서 초안 만들기" }).click();
  await expect(page).toHaveURL("/cases/201/statement");
  await expect(page.getByRole("textbox", { name: "사실 1" })).toHaveValue(
    state.items[0].content,
  );
});
test("chat keeps the cursor in the box while the lawyer answers and shows the law it mentioned", async ({
  page,
}) => {
  await authenticate(page);
  await installApi(page);
  await page.goto("/cases/201/consult");
  const input = page.getByRole("textbox", { name: "상담 메시지" });
  await input.fill("일주일 전에 룸메가 우산을 빌려 갔어요.");
  await input.press("Enter");
  await expect(
    page.getByText("확인했습니다. 당시 합의한 내용을 함께 정리해볼게요."),
  ).toBeVisible();
  await expect(input).toBeFocused();
  await page.keyboard.type("세 번이나 달라고 했어요.");
  await expect(input).toHaveValue("세 번이나 달라고 했어요.");
  const laws = page.getByRole("list", { name: "이 답의 근거 법령" });
  await expect(laws).toContainText("민법 제613조");
  await expect(laws).toContainText("빌려 쓴 물건 그대로 돌려주기");
});
test("statement confirm is reviewable, saves edits and enters courtroom", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page);
  state.jury.opponentAgreed = false;
  await page.goto("/cases/201/statement");
  await page
    .getByRole("textbox", { name: "사실 1" })
    .fill("확인한 구매 비용은 각 5만 원입니다.");
  await page.getByRole("button", { name: "진술서 제출하기" }).click();
  await expect(page.getByRole("dialog")).toBeVisible();
  expect(state.requests.some((r) => r.path.endsWith("/confirm"))).toBeFalsy();
  const submit = page.getByRole("button", { name: "확인하고 제출" });
  await expect(submit).toBeDisabled();
  await page.getByRole("radio", { name: "우리끼리만" }).check();
  await submit.click();
  await expect(page).toHaveURL("/cases/201");
  expect(state.items[0].content).toBe("확인한 구매 비용은 각 5만 원입니다.");
  expect(state.confirmed).toBeTruthy();
  expect(state.requests.find((r) => r.path.endsWith("/confirm")).body).toEqual({
    openToJury: false,
  });
});
test("statement review checks the latest jury request without losing edits", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page);
  state.jury.opponentAgreed = false;
  await page.goto("/cases/201/statement");
  await page.getByRole("textbox", { name: "사실 1" }).fill("수정한 내용");
  state.jury.opponentAgreed = true;
  await page.getByRole("button", { name: "진술서 제출하기" }).click();
  await expect(page.getByRole("dialog")).toContainText(
    "상대가 배심원 투표를 선택했어요",
  );
  await expect(page.getByRole("radio", { name: "우리끼리만" })).toHaveCount(0);
  await page.getByRole("radio", { name: "동의하지 않아요" }).check();
  await page.getByRole("button", { name: "확인하고 제출" }).click();
  await expect(page).toHaveURL("/cases/201");
  expect(state.items[0].content).toBe("수정한 내용");
  expect(state.jury.mine).toBe(false);
});
test("creator can shorten and close voting while staying public", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page);
  state.jury.published = true;
  Object.assign(state.privateCase, { type: "PUBLIC", status: "DELIBERATING" });
  await page.goto("/cases/201");
  await page.getByRole("button", { name: "1분 뒤 마감" }).click();
  await page.getByRole("button", { name: "마감 확정" }).click();
  await expect(page.locator("#jury .deadline")).toContainText("초 남음");
  await page.getByRole("button", { name: "지금 투표 마감" }).click();
  await page.getByRole("button", { name: "마감 확정" }).click();
  await expect(page.locator("#jury")).toContainText("판결을 기다립니다");
  expect(state.jury.published).toBe(true);
});
test("connected jury receives comment events without polling", async ({
  page,
}) => {
  await page.addInitScript(() => {
    window.EventSource = class extends EventTarget {
      constructor(url) {
        super();
        window.juryStream = this;
        this.url = url;
      }
      close() {
        this.closed = true;
      }
    };
  });
  const state = await installApi(page);
  await page.goto("/cases/101");
  await page.waitForFunction(() =>
    window.juryStream?.url.includes("/cases/101/comments/stream"),
  );
  await page.evaluate(() => {
    const comments = [
      {
        commentId: 42,
        nickname: "라면물조절사",
        content: "실시간 수신",
        createdAt: new Date().toISOString(),
      },
    ];
    window.juryStream.dispatchEvent(
      new MessageEvent("state", { data: JSON.stringify({ comments }) }),
    );
  });
  await expect(page.getByText("실시간 수신")).toBeVisible();
  await page.waitForTimeout(3200);
  expect(state.requests.filter((r) => r.path === "/comments")).toHaveLength(0);
  await page.getByRole("button", { name: "재판 기록", exact: true }).click();
  await expect
    .poll(() => page.evaluate(() => window.juryStream.closed))
    .toBe(true);
});
test("jury polling keeps both drafts and the final countdown", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page);
  state.voteDeadline = new Date(Date.now() + 55000).toISOString();
  state.comments = Array.from({ length: 20 }, (_, i) => ({
    commentId: i + 1,
    nickname: "배심원",
    content: `이전 글 ${i + 1}`,
    createdAt: new Date().toISOString(),
  }));
  await page.goto("/cases/101");
  await expect(page.locator("#jury.urgent")).toContainText("초 남음");
  await page.getByRole("radio", { name: "화해 권고" }).check();
  await page.getByLabel("판단 이유").fill("작성 중");
  await page.getByLabel("의견 작성").fill("내 글");
  const list = page.locator(".discussion .comment-list");
  await expect(list.locator("li").first()).toContainText("이전 글 20");
  await list.evaluate((el) => {
    el.scrollIntoView({ block: "center", behavior: "instant" });
    el.scrollTop = 500;
  });
  const anchor = list.getByText("이전 글 15", { exact: true });
  const position = () =>
    anchor.evaluate(
      (el) =>
        el.getBoundingClientRect().top -
        el.closest("ul").getBoundingClientRect().top,
    );
  const offset = await position();
  state.comments.push({
    commentId: 21,
    nickname: "다른 사람",
    content: "새 의견입니다",
    createdAt: new Date().toISOString(),
  });
  const latest = page.getByRole("button", { name: /새 글 보기/ });
  await expect(latest).toBeVisible({ timeout: 4500 });
  expect(Math.abs((await position()) - offset)).toBeLessThanOrEqual(1);
  await latest.click();
  expect(await list.evaluate((el) => el.scrollTop)).toBe(0);
  await expect(list.locator("li").first()).toContainText("새 의견입니다");
  await expect(page.getByText("새 의견입니다")).toBeInViewport();
  await expect(page.getByLabel("판단 이유")).toHaveValue("작성 중");
  await expect(page.getByLabel("의견 작성")).toHaveValue("내 글");
  expect(
    state.requests.filter((r) => r.path === "/comments").length,
  ).toBeLessThanOrEqual(2);
});
test("parties agree to open a trial and either one can take it back", async ({
  page,
}) => {
  await authenticate(page, "USER");
  const state = await installApi(page, { confirmed: true });
  state.privateCase.status = "ARGUING";
  state.privateCase.currentRound = 1;
  await page.goto("/cases/201");
  await page.getByRole("button", { name: "배심원석", exact: true }).click();
  const consent = page.getByRole("region", { name: "공개 설정" });
  await expect(consent).toContainText("상대가 배심원 투표를 선택했어요");
  await consent.getByRole("button", { name: "동의해요" }).click();
  await expect(consent).toContainText("모두에게 공개돼요");
  expect(state.jury.mine).toBe(true);

  state.jury.published = true;
  state.privateCase.type = "PUBLIC";
  state.privateCase.status = "DELIBERATING";
  await page.reload();
  await expect(consent).toContainText("모두에게 공개된 재판이에요");
  await consent.getByRole("button", { name: "비공개로 바꾸기" }).click();
  expect(state.jury.published).toBe(true);
  await page
    .getByRole("dialog")
    .getByRole("button", { name: "비공개로 바꾸기" })
    .click();
  await expect(consent).toContainText("우리끼리만");
  expect(state.jury.published).toBe(false);
});
test("SSE 401 clears session and redirects back to protected chat after login", async ({
  page,
}) => {
  await authenticate(page);
  await installApi(page, { consult401: true });
  await page.goto("/cases/201/consult");
  await page.getByRole("textbox", { name: "상담 메시지" }).fill("메시지 전송");
  await page.getByRole("button", { name: "메시지 보내기" }).click();
  await expect(page).toHaveURL(/login\?redirect=/);
  expect(
    await page.evaluate(() => localStorage.getItem("court.token")),
  ).toBeNull();
});
test("full-width jury ballot sits above chat and the shared message list", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/cases/101");
  const ballot = page.locator("#jury");
  const composer = page.locator(".discussion .comment-composer");
  await expect(composer).toBeVisible();
  const layout = await page.locator(".jury-layout").evaluate((el) => {
    const vote = el.querySelector("#jury").getBoundingClientRect();
    const form = el
      .querySelector("form.comment-composer")
      .getBoundingClientRect();
    return vote.width === el.clientWidth && vote.bottom <= form.top;
  });
  expect(layout).toBe(true);
  await page.getByLabel("의견 작성").fill("제 생각은 조금 달라요.");
  await page.getByLabel("의견 작성").press("Enter");
  await expect(page.locator(".discussion .comment-list")).toContainText(
    "제 생각은 조금 달라요.",
  );
  await page.getByRole("radio", { name: "화해 권고" }).check();
  await page.getByLabel("판단 이유").fill("서로 양보해요.");
  await page.getByRole("button", { name: "배심원 의견 제출" }).click();
  await expect(page.locator(".discussion .comment-list")).toContainText(
    "서로 양보해요.",
  );
  expect(state.requests.filter((r) => r.path.endsWith("/jurors"))).toHaveLength(
    1,
  );
});
test("guest can resume a previous case after switching identities", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/enter");
  await page.evaluate(() => {
    const previous = {
      entryNumber: "9876543210",
      caseId: 100,
      caseNo: "2026가소100",
      side: "D",
    };
    localStorage.setItem("court.entries", JSON.stringify([previous]));
  });
  await page.reload();
  await page.getByLabel("입장번호", { exact: true }).fill("12345 67890");
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page.getByRole("button", { name: "입장하기", exact: true }).click();
  await expect(page).toHaveURL("/cases/201/room");
  await page.getByRole("link", { name: "내 재판", exact: true }).click();
  await page.getByRole("link", { name: /2026가소100/ }).click();
  await expect(page.getByLabel("입장번호", { exact: true })).toHaveValue(
    "9876543210",
  );
  await expect(page.getByLabel("비밀번호 4자리", { exact: true })).toHaveValue(
    "",
  );
  expect(page.url()).not.toContain("9876543210");
});

test("jury time uses absolute timestamps and newest first in Seoul", async ({
  browser,
}) => {
  const page = await browser.newPage({ timezoneId: "Asia/Seoul" });
  const now = Date.now();
  await installApi(page, {
    comments: [
      {
        commentId: 21,
        content: "이전 글",
        createdAt: new Date(now - 120000).toISOString(),
        createdAtMillis: now - 120000,
      },
      {
        commentId: 22,
        content: "지금 쓴 글",
        createdAt: new Date(now).toISOString().slice(0, -1),
        createdAtMillis: now,
      },
    ],
  });
  await page.goto("/cases/101");
  const rows = page.locator(".discussion .comment-list li");
  await expect(rows.first()).toContainText("지금 쓴 글");
  await expect(rows.first().locator("time")).toHaveText("방금");
  await expect(rows.filter({ hasText: "이전 글" }).locator("time")).toHaveText(
    "2분 전",
  );
  await page.close();
});

test("after voting closes a guest can comment during recess without a ballot", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/cases/103");
  await page.getByRole("button", { name: "배심원석", exact: true }).click();
  await expect(page.locator("#jury input[type=radio]")).toHaveCount(0);
  await page.getByLabel("의견 작성").fill("판결 기다리는 중입니다.");
  await page.getByRole("button", { name: "전송", exact: true }).click();
  await expect(page.getByText("판결 기다리는 중입니다.")).toBeVisible();
  expect(
    state.requests.filter((r) => r.path === "/cases/103/jurors"),
  ).toHaveLength(1);
});
test("a guest can vote directly without joining or logging in", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/cases/101");
  const joins = () => state.requests.filter((r) => r.path.endsWith("/jurors"));
  await page.getByRole("radio", { name: "화해 권고" }).check();
  await page.getByLabel("판단 이유").fill("함께 사용했습니다.");
  expect(joins()).toHaveLength(0);
  await page.getByRole("button", { name: "배심원 의견 제출" }).click();
  await expect(page.getByText("제출한 의견", { exact: true })).toBeVisible();
  await expect(page.locator("#jury")).toContainText("라면물조절사");
  expect(joins()).toHaveLength(1);
});
test("a guest juror gets one nickname for comments and voting without login", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/cases/101");
  await page.getByLabel("의견 작성").fill("기록을 더 읽어 볼게요.");
  await page.getByRole("button", { name: "전송", exact: true }).click();
  await expect(page.getByText("기록을 더 읽어 볼게요.")).toBeVisible();
  await page.getByRole("radio", { name: "화해 권고" }).check();
  await page.getByLabel("판단 이유").fill("함께 사용했습니다.");
  await page.getByRole("button", { name: "배심원 의견 제출" }).click();
  await expect(page.getByText("제출한 의견", { exact: true })).toBeVisible();
  await page.reload();
  await expect(page.locator("#jury")).toContainText("라면물조절사");
  await expect(page.getByRole("radio", { name: "화해 권고" })).toHaveCount(0);
  expect(state.requests.filter((r) => r.path.endsWith("/jurors"))).toHaveLength(
    1,
  );
});
test("juror can submit a choice and read it without exposing other choices early", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page);
  await page.goto("/cases/101");
  await page.getByRole("radio", { name: "화해 권고" }).check();
  await page
    .getByLabel("판단 이유")
    .fill("서로의 사용 기간을 함께 고려하면 좋겠습니다.");
  await page.getByRole("button", { name: "배심원 의견 제출" }).click();
  await expect(page.getByText("제출한 의견", { exact: true })).toBeVisible();
  expect(state.myVote.choice).toBe("SETTLE");
});
test("courtroom plays the record scene by scene and keeps the private lean local", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page);
  await page.goto("/cases/101");
  const stage = page.getByRole("region", { name: "법정" });
  await stage.getByRole("button", { name: "재판 입장하기" }).click();
  await stage.getByRole("button", { name: "멈추기" }).click();
  await expect(stage.locator(".bubble header b")).toHaveText("AI 판사");
  await stage.getByRole("button", { name: "모두진술", exact: true }).click();
  await stage.getByRole("button", { name: "멈추기" }).click();
  await expect(stage.locator(".round-title")).toContainText("모두진술");
  const speakers = new Set();
  for (let i = 0; i < 20; i++) {
    if (await stage.locator(".lean-picks").count()) break;
    speakers.add(await stage.locator(".bubble header b").textContent());
    await page.keyboard.press("ArrowRight");
  }
  expect([...speakers]).toEqual(
    expect.arrayContaining(["원고 측 AI 변호사", "피고 측 AI 변호사"]),
  );
  await stage.getByRole("button", { name: "피고 쪽" }).click();
  await expect(stage.locator(".my-balance")).toContainText("피고");
  expect(
    state.requests.some((r) => r.method !== "GET" && r.path.includes("/101")),
  ).toBeFalsy();
  await page.reload();
  await stage.getByRole("button", { name: "보던 곳부터 이어 보기" }).click();
  await expect(stage.locator(".dialogue")).toBeVisible();
});
test("invite to a trial that already started only lets the guest watch", async ({
  page,
}) => {
  const state = await installApi(page);
  state.privateCase.defendantId = null;
  state.privateCase.status = "ARGUING";
  await page.goto("/invite/test-invite");
  await expect(page.getByText("이 재판은 이미 시작됐어요.")).toBeVisible();
  await expect(page.getByLabel("비밀번호 4자리")).toHaveCount(0);
  await expect(
    page.getByRole("link", { name: "재판 구경하기" }),
  ).toHaveAttribute("href", "/cases/201");
});
test("plaintiff can share an invite message or start without the opponent", async ({
  page,
  context,
}) => {
  await authenticate(page);
  await context.grantPermissions(["clipboard-read", "clipboard-write"]);
  const state = await installApi(page, { confirmed: true });
  state.privateCase.defendantId = null;
  state.privateCase.defendantNickname = null;
  await page.addInitScript(() => {
    delete Navigator.prototype.share;
    window.confirm = () => true;
  });
  await page.goto("/cases/201/room");
  await page.getByRole("button", { name: "초대 보내기" }).click();
  await expect(page.getByRole("status")).toContainText(
    "초대 메시지를 복사했어요",
  );
  const copied = await page.evaluate(() => navigator.clipboard.readText());
  expect(copied).toContain("재판을 열었어요");
  expect(copied).toContain("/invite/test-invite");
  await page.getByRole("button", { name: "상대 없이 바로 시작" }).click();
  await expect(page).toHaveURL("/cases/201");
  expect(
    state.requests.some(
      (r) => r.method === "POST" && r.path === "/cases/201/defender",
    ),
  ).toBeTruthy();
});
test("in a recess the party picks a plan for the lawyer, hidden as a choice", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page, {
    huddle: {
      round: 1,
      ready: false,
      opponentReady: false,
      opponentAi: false,
      opensAt: "2030-12-12T18:00:00",
    },
    args201: [
      {
        round: 1,
        side: "P",
        summary: "공동 구매였습니다.",
        content: "원고 변론",
      },
      {
        round: 1,
        side: "D",
        summary: "사용 기간이 다릅니다.",
        content: "피고 변론",
      },
    ],
  });
  Object.assign(state.privateCase, { status: "ARGUING", currentRound: 1 });
  await page.goto("/cases/201");
  const stage = page.getByRole("region", { name: "법정" });
  await stage.getByRole("button", { name: "작전 회의로 바로 가기" }).click();
  const huddle = stage.getByRole("region", { name: "작전 회의" });
  await expect(huddle).toContainText("상대는 사용 기간을 내세우고 있어요.");
  await huddle.getByRole("radio", { name: /약속 강조/ }).click();
  await huddle.getByRole("textbox").fill("카톡으로 나누자고 한 기록이 있어요.");
  await huddle.getByRole("button", { name: "이 작전으로 가요" }).click();
  await expect(huddle).toContainText("상대가 작전을 짜는 중이에요.");
  expect(state.instruction).toBe(
    "나누기로 약속한 점을 강조해 주세요.\n추가로 알려 드려요: 카톡으로 나누자고 한 기록이 있어요.",
  );
});
test("a lawyer's citation is a single source link with details in the record", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/cases/101");
  const stage = page.getByRole("region", { name: "법정" });
  await stage.getByRole("button", { name: "재판 입장하기" }).click();
  await stage.getByRole("button", { name: "모두진술", exact: true }).click();
  await stage.getByRole("button", { name: "멈추기" }).click();
  const card = stage.locator(".evidence");
  for (let i = 0; i < 12 && !(await card.count()); i++)
    await page.keyboard.press("ArrowRight");
  await expect(card).toHaveText("출처 · 민법 제613조");
  await expect(card.getByRole("link")).toHaveAttribute(
    "href",
    new URL("https://www.law.go.kr/법령/민법/제613조").href,
  );
  await expect(card.getByRole("link")).toHaveAttribute("target", "_blank");
  await page.getByRole("button", { name: "재판 기록", exact: true }).click();
  await page
    .locator("details.fold > summary")
    .filter({ hasText: "모두진술" })
    .click();
  await page.getByText("전문 읽기").first().click();
  await expect(page.getByText("원고 측의 전체 변론 기록입니다.")).toBeVisible();
  await expect(page.getByText("[사실1]")).toHaveCount(0);
  await expect(page.locator(".grounds").first()).toContainText(
    "빌린 물건은 약속한 때에 돌려줘야 합니다.",
  );
  await expect(
    page.getByRole("heading", { name: "이 변론의 근거" }).first(),
  ).toBeVisible();
});
test("gift resale shows the Supreme Court source in the courtroom and record", async ({
  page,
}) => {
  const url = "https://law.go.kr/LSW/precInfoP.do?precSeq=144219";
  const summary = "대법원 2010다5878은 증여 부동산의 상속세 부담을 다뤘습니다.";
  await installApi(page, {
    arguments: [
      {
        round: 1,
        side: "P",
        summary,
        content: summary,
        grounds: [
          {
            type: "COURT",
            ref: "2010다5878",
            title: "대법원 구상금",
            plain: "별도 의무의 합의를 살핍니다.",
            url,
          },
        ],
      },
    ],
  });
  await page.goto("/cases/101");
  const stage = page.getByRole("region", { name: "법정" });
  await stage.getByRole("button", { name: "재판 입장하기" }).click();
  await stage.getByRole("button", { name: "모두진술", exact: true }).click();
  await stage.getByRole("button", { name: "멈추기" }).click();
  const card = stage.locator(".evidence");
  for (let i = 0; i < 12 && !(await card.count()); i++)
    await page.keyboard.press("ArrowRight");
  await expect(card).toHaveText("출처 · 2010다5878");
  await expect(card.getByRole("link")).toHaveAttribute("href", url);
  await page.getByRole("button", { name: "재판 기록", exact: true }).click();
  await page
    .locator("details.fold > summary")
    .filter({ hasText: "모두진술" })
    .click();
  await page.getByText("전문 읽기").first().click();
  await expect(
    page.locator(".law-list a").filter({ hasText: "2010다5878" }).first(),
  ).toHaveAttribute("href", url);
});

test("records load cited laws only when expanded and link to the original", async ({
  page,
}) => {
  const law = {
    ref: "민법 제613조",
    excerpt: "조문 발췌",
    url: "https://www.law.go.kr/법령/민법/제613조",
  };
  const state = await installApi(page, { citedLaws: [law] });
  await page.goto("/precedents?q=공동");
  const panel = page.locator(".verdict-laws");
  await expect(panel).toBeVisible();
  const loads = () => state.requests.filter((r) => r.path.endsWith("/verdict"));
  expect(loads()).toHaveLength(0);
  await panel.locator("summary").click();
  await expect(panel.getByText("조문 발췌")).toBeVisible();
  await expect(panel.locator(".law-source")).toHaveAttribute(
    "href",
    new URL(law.url).href,
  );
  await panel.locator("summary").click();
  await panel.locator("summary").click();
  expect(loads()).toHaveLength(1);
  expect(state.requests.some((r) => r.path === "/legal/search")).toBe(false);
});
test("verdict separates search matches from actual citations", async ({
  page,
}) => {
  const state = await installApi(page, {
    lawMatches: [{ ref: "민법 제613조", content: "참고용 조문" }],
  });
  await page.goto("/cases/301/verdict");
  await page.getByRole("button", { name: "바로 결과 보기" }).click();
  const panel = page.locator(".verdict-laws");
  await panel.locator("summary").click();
  await expect(panel.getByText("참고용 조문")).toBeVisible();
  await expect(panel).toContainText("참고 자료입니다");
  expect(
    state.requests.find((r) => r.path === "/legal/search").query.strict,
  ).toBe("true");
});
test("private verdict never sends case details to law search", async ({
  page,
}) => {
  const state = await installApi(page, { verdictType: "PRIVATE" });
  await page.goto("/cases/301/verdict");
  await page.getByRole("button", { name: "바로 결과 보기" }).click();
  const panel = page.locator(".verdict-laws");
  await panel.locator("summary").click();
  await expect(panel.getByText(/비공개 사건은/)).toBeVisible();
  expect(state.requests.some((r) => r.path === "/legal/search")).toBe(false);
});
test("verdict is announced before the document opens, and can be skipped", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/cases/301/verdict");
  const reveal = page.getByRole("region", { name: "선고" });
  await expect(page.locator("#judgment")).toBeHidden();
  await reveal.getByRole("button", { name: "바로 결과 보기" }).click();
  await expect(reveal.locator(".result strong")).toBeVisible();
  await expect(page.locator("#judgment")).toBeVisible();
  await reveal.getByRole("button", { name: "판결 이유 읽기" }).click();
  await expect(page.locator("#judgment")).toBeInViewport();
});
test("board visitors get one nickname on first comment and keep it after reload", async ({
  page,
}) => {
  const state = await installApi(page);
  const joins = () =>
    state.requests.filter((r) => r.path === "/boards/1/commenters");
  await page.goto("/boards/1");
  const input = page.getByLabel("의견 작성");
  await input.fill("첫 댓글입니다.");
  expect(joins()).toHaveLength(0);
  await page.locator(".comment-composer button").click();
  await expect(page.getByText("첫 댓글입니다.")).toBeVisible();
  await page.reload();
  await input.fill("두 번째 댓글입니다.");
  await page.locator(".comment-composer button").click();
  await expect(page.getByText("두 번째 댓글입니다.")).toBeVisible();
  expect(joins()).toHaveLength(1);
  expect(state.comments[0]).toMatchObject({ targetType: "BOARD", targetId: 1 });
});
test("comments default to newest first and switch order without fetching", async ({
  page,
}) => {
  const state = await installApi(page);
  const createdAt = "2026-12-01T10:00:00";
  state.comments = [
    { commentId: 1, content: "먼저 쓴 글", createdAt },
    { commentId: 3, content: "방금 쓴 글", createdAt: "2026-12-01T10:01:00" },
    { commentId: 2, content: "같은 초에 쓴 글", createdAt },
  ];
  await page.goto("/boards/1");
  const rows = page.locator(".comment-list li");
  const order = page.getByLabel("댓글 정렬");
  await expect(rows.first()).toContainText("방금 쓴 글");
  await expect(rows.nth(1)).toContainText("같은 초에 쓴 글");
  await order.selectOption("oldest");
  await expect(rows.first()).toContainText("먼저 쓴 글");
  await order.selectOption("latest");
  await expect(rows.first()).toContainText("방금 쓴 글");
  expect(state.requests.filter((r) => r.path === "/comments")).toHaveLength(1);
});
test("compact verdict shows the first three comments in the selected order", async ({
  page,
}) => {
  const state = await installApi(page);
  state.comments = [1, 2, 3, 4].map((commentId) => ({
    commentId,
    content: `의견 ${commentId}`,
    createdAt: "2026-12-01T10:00:00",
  }));
  await page.goto("/cases/301/verdict");
  await page.getByRole("button", { name: "바로 결과 보기" }).click();
  const rows = page.locator(".comment-list li");
  await expect(rows).toHaveCount(3);
  await expect(rows.first()).toContainText("의견 4");
  await page.getByRole("button", { name: "댓글 1개 더 보기" }).click();
  await expect(rows).toHaveCount(4);
  await page.getByLabel("댓글 정렬").selectOption("oldest");
  await page.getByRole("button", { name: "댓글 접기" }).click();
  await expect(rows).toHaveCount(3);
  await expect(rows.first()).toContainText("의견 1");
});
test("a guest can comment on a public verdict without voting", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/cases/301/verdict");
  await page.getByRole("button", { name: "바로 결과 보기" }).click();
  await page.getByLabel("의견 작성").fill("판결 이유에 공감합니다.");
  await page.locator(".comment-composer button").click();
  await expect(page.getByText("판결 이유에 공감합니다.")).toBeVisible();
  expect(state.requests.filter((r) => r.path.endsWith("/jurors"))).toHaveLength(
    1,
  );
  expect(state.myVote).toBeFalsy();
});
test("replay defers comments and votes until the jury tab opens", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/cases/301?stay=1");
  await expect(
    page.getByRole("heading", { name: "양측의 진술" }),
  ).toBeVisible();
  const juryReads = () =>
    state.requests.filter(
      (r) => r.path === "/comments" || r.path.endsWith("/votes"),
    );
  expect(juryReads()).toHaveLength(0);
  await page.getByRole("button", { name: "배심원석", exact: true }).click();
  await expect.poll(() => juryReads().length).toBe(2);
});
test("court shows one panel at a time below the stage", async ({ page }) => {
  await installApi(page);
  await page.goto("/cases/101");
  await expect(page.locator("#jury")).toBeVisible();
  await expect(page.getByRole("heading", { name: "양측의 진술" })).toHaveCount(
    0,
  );
  await page.getByRole("button", { name: "재판 기록", exact: true }).click();
  await expect(page.locator("#jury")).toBeHidden();
  await expect(
    page.getByRole("heading", { name: "양측의 진술" }),
  ).toBeVisible();
  await page.getByRole("button", { name: "배심원석", exact: true }).click();
  await expect(
    page.getByRole("heading", { name: "배심원의 이야기" }),
  ).toBeVisible();
});
test("mobile menu, all principal screens and no horizontal overflow", async ({
  page,
}) => {
  await authenticate(page);
  await installApi(page);
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto("/");
  await page.getByRole("button", { name: "메뉴 열기" }).click();
  await expect(
    page.getByRole("navigation", { name: "모바일 메뉴" }),
  ).toBeVisible();
  await page
    .getByRole("navigation", { name: "모바일 메뉴" })
    .getByRole("link", { name: "내 기록", exact: true })
    .click();
  await expect(page).toHaveURL("/my-cases");
  await expect(
    page.getByRole("navigation", { name: "모바일 메뉴" }),
  ).toHaveCount(0);
  for (const url of [
    "/",
    "/cases",
    "/cases/new",
    "/consultations/new",
    "/cases/201/room",
    "/invite/test-invite",
    "/cases/201/consult",
    "/cases/201/statement",
    "/cases/101",
    "/cases/301/verdict",
    "/me",
    "/precedents",
    "/rankings",
    "/boards",
    "/admin",
  ]) {
    await page.goto(url);
    await settle(page);
    await expect(page.locator("h1").first()).toBeVisible();
    expect(
      await page.evaluate(
        () => document.documentElement.scrollWidth - innerWidth,
      ),
      url,
    ).toBeLessThanOrEqual(1);
    if (url === "/")
      await page.screenshot({ path: `${shotDir}/home-mobile-fixture.png` });
    if (url === "/cases/201/consult")
      await page.screenshot({ path: `${shotDir}/consult-mobile-fixture.png` });
  }
});
test("every route renders without runtime exceptions or unhandled API contracts", async ({
  page,
}) => {
  test.slow(); // 화면을 모두 여는 테스트라 느린 PC 에서는 기본 30초를 넘습니다
  await authenticate(page);
  await installApi(page);
  const errors = [],
    unhandled = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("response", (r) => {
    if (r.status() === 501) unhandled.push(r.url());
  });
  for (const url of [
    "/",
    "/cases",
    "/cases/new",
    "/consultations/new",
    "/my-cases",
    "/cases/201/room",
    "/invite/test-invite",
    "/cases/201/consult",
    "/cases/201/statement",
    "/cases/101",
    "/cases/301/verdict",
    "/me",
    "/precedents?q=공동",
    "/rankings",
    "/notices",
    "/notices/new",
    "/notices/1",
    "/notices/1/edit",
    "/boards",
    "/boards/new",
    "/boards/1",
    "/boards/1/edit",
    "/qna",
    "/qna/new",
    "/qna/1",
    "/qna/1/edit",
    "/admin",
    "/missing-page",
  ]) {
    await page.goto(url);
    await expect(page.locator("h1,h3").first()).toBeVisible();
    await settle(page);
    const shots = {
      "/cases/201/room": "room",
      "/cases/201/consult": "consult",
      "/cases/201/statement": "statement",
      "/cases/101": "court",
      "/cases/301/verdict": "verdict",
    };
    if (shots[url])
      await page.screenshot({
        path: `${shotDir}/${shots[url]}-desktop-fixture.png`,
      });
  }
  expect(errors).toEqual([]);
  expect(unhandled).toEqual([]);
});
test("signup and login forms render and reject external redirect", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/signup");
  await expect(
    page.getByRole("heading", { name: /함께|가입|시작/ }).first(),
  ).toBeVisible();
  await page.goto("/login?redirect=https://example.invalid");
  await page.getByLabel("이메일").fill("test@example.invalid");
  await page.getByLabel("비밀번호", { exact: true }).fill("test-password");
  await page.getByRole("button", { name: "로그인", exact: true }).click();
  await expect(page).toHaveURL("/");
});

test("a logged-out visitor can watch a public trial while it is still being argued", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/cases/100"); // 공개 · 변론 중 (ARGUING)
  const stage = page.getByRole("region", { name: "법정" });
  await expect(
    stage.getByRole("button", { name: "재판 입장하기" }),
  ).toBeVisible();
  await expect(
    page.getByRole("button", { name: "로그인 없이 배심원 참여" }),
  ).toHaveCount(0); // 투표는 변론이 끝난 뒤에 열립니다
  await stage.getByRole("button", { name: "재판 입장하기" }).click();
  await expect(
    stage.getByRole("button", { name: "모두진술", exact: true }),
  ).toBeVisible();
});

test("the jury box shows how many jurors have voted while the vote is open", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/cases/101"); // 공개 · 투표 중 (DELIBERATING)
  await expect(page.locator(".vote-count")).toContainText(/\d+명이 투표했어요/);
});

test("a tied jury is shown as split, not as votes for settlement", async ({
  page,
}) => {
  await installApi(page, {
    verdictJury: { P: 2, D: 2, SETTLE: 0, result: "SETTLE" },
  });
  await page.goto("/cases/301/verdict");
  await page.getByRole("button", { name: "바로 결과 보기" }).click();
  const result = page.locator(".jury-result");
  await expect(result).toContainText("배심원 4명의 의견이 팽팽하게 갈렸어요");
  await expect(result).not.toContainText("판단은");
});
