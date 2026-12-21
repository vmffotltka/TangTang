import { test, expect } from "@playwright/test";

/** 라이브 배심 (발표장 QR 투표) - API 는 가짜로, SSE 는 짧게 끊어 다음 상태로 다시 붙게 합니다. */
const CODE = "QDFB82";
const CASE = {
  caseId: 9,
  caseNo: "2026가소9",
  title: "취소된 공동 여행, 예약금은 누가 부담할까?",
  category: "돈",
  summary: "여행 일주일 전 한 사람이 참여를 취소했습니다.",
};
const base = { code: CODE, jurors: 25, listeners: 3, rounds: 0, case: CASE };
const VOTING = {
  ...base,
  phase: "VOTING",
  votes: 3,
  opinions: [{ name: "3열 정의의 사도", opinion: "취소한 사람이 내야죠" }],
};
const REVEALED = {
  ...base,
  phase: "REVEALED",
  rounds: 1,
  votes: 20,
  opinions: [],
  result: {
    tally: { P: 10, D: 6, SETTLE: 4 },
    audience: "P",
    ruling: "P",
    orderText: "피고는 예약금의 절반을 원고에게 돌려준다.",
    matched: true,
  },
  top: [
    { memberId: 1, name: "3열 정의의 사도", hits: 1, votes: 1 },
    { memberId: 2, name: "판사님 팬", hits: 1, votes: 1 },
  ],
};

/** live.state 를 바꾸면 다음 재연결 때 그 상태가 갑니다. */
async function installLive(page, first, extra = async () => false) {
  const seen = { state: first, votes: [] };
  await page.route(
    (u) => u.pathname.startsWith("/api/"),
    async (route) => {
      const req = route.request();
      const url = new URL(req.url());
      if (await extra(route, url, req, seen)) return;
      if (url.pathname === `/api/live/${CODE}/stream`) {
        return route.fulfill({
          status: 200,
          contentType: "text/event-stream",
          body: `retry: 100\nevent: state\ndata: ${JSON.stringify(seen.state)}\n\n`,
        });
      }
      if (url.pathname === "/api/cases")
        return route.fulfill({ json: { items: [], total: 0 } });
      return route.fulfill({ status: 404, json: { message: "없음" } });
    },
  );
  return seen;
}

test("live screen keeps votes blind, then shows the verdict bars and top jurors", async ({
  page,
}) => {
  const live = await installLive(page, VOTING);
  await page.goto(`/live/${CODE}/screen`);
  await expect(
    page.getByText("공개 전까지 누가 어느 쪽인지는 가려집니다"),
  ).toBeVisible();
  await expect(page.locator(".counter strong")).toHaveText("3");
  await expect(page.getByText("취소한 사람이 내야죠")).toBeVisible();
  await expect(page.locator(".verdict-reveal")).toHaveCount(0);
  await expect(page.locator("img.qr")).toHaveAttribute(
    "src",
    /^data:image\/svg\+xml/,
  );

  live.state = REVEALED;
  const reveal = page.locator(".verdict-reveal");
  await expect(reveal).toBeVisible({ timeout: 5000 });
  // 전역 .reveal(스크롤 등장 효과) 이름과 겹쳐 투명해졌던 회귀
  await expect(reveal).toHaveCSS("opacity", "1");
  await expect(page.getByText("민심과 AI 판결이 같았습니다")).toBeVisible();
  await expect(page.locator(".bar-row.p .num")).toHaveText("10표 · 50%");
  await expect(page.locator(".bar-row.p .ai-tag")).toHaveText("AI 판사");
  await expect(
    page.getByRole("heading", { name: "족집게 배심원 TOP 3" }),
  ).toBeVisible();
  await expect(page.locator(".podium li").first()).toContainText(
    "3열 정의의 사도",
  );
});

test("audience phone joins with a name, votes once and sees its own result", async ({
  page,
}) => {
  const voting = {
    ...VOTING,
    case: { ...CASE, voteDeadline: new Date(Date.now() + 55000).toISOString() },
  };
  const seen = await installLive(page, voting, async (route, url, req, s) => {
    if (url.pathname === `/api/live/${CODE}/join`) {
      await route.fulfill({
        json: {
          accessToken: "guest-token",
          member: {
            memberId: 77,
            nickname: "배심원-1",
            role: "USER",
            accountType: "GUEST",
          },
          code: CODE,
          name: JSON.parse(req.postData()).name,
        },
      });
      return true;
    }
    if (url.pathname === "/api/cases/9/votes" && req.method() === "POST") {
      s.votes.push(JSON.parse(req.postData()));
      await route.fulfill({ status: 201, json: { voteId: 1 } });
      return true;
    }
    return false;
  });
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto(`/live/${CODE}`);
  await page.getByLabel(/화면에 보일 이름/).fill("발표 듣는 중");
  await page.getByRole("button", { name: "배심원석에 앉기" }).click();
  await expect(page.getByText("발표 듣는 중", { exact: true })).toBeVisible();
  await expect(page.getByRole("heading", { name: CASE.title })).toBeVisible();

  await expect(page.getByRole("timer")).toContainText("투표 마감까지");
  await expect(page.getByText(/취소한 사람이 내야죠/)).toBeVisible();
  await page.getByRole("radio", { name: "피고 승" }).click();
  await expect(page.getByLabel("한 줄 의견")).toHaveValue(
    "피고 쪽 사정이 더 이해돼요",
  );
  await page.getByRole("button", { name: "이 평결로 투표" }).click();
  await expect(page.getByText("투표 완료")).toBeVisible();
  expect(seen.votes).toEqual([
    { choice: "D", opinion: "피고 쪽 사정이 더 이해돼요" },
  ]);
  expect(await page.evaluate(() => localStorage.getItem("court.token"))).toBe(
    "guest-token",
  );
});
