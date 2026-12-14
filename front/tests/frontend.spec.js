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
  ).toHaveAttribute("href", "/cases/301/verdict");
  expect(
    await page.locator("#public-cases .status-badge").allTextContents(),
  ).toEqual(["재판 종료", "진행 중", "진행 중"]);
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
test("public list includes recent verdicts and filters ongoing cases without duplicates", async ({
  page,
}) => {
  await installApi(page);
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
test("scale: opposite lean, fixed pedestal, level pans and reduced motion", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/");
  await settle(page);
  const sample = async (time) =>
    page.evaluate(async (t) => {
      for (const el of document.querySelectorAll(".scale-assembly,.scale-pan"))
        for (const a of el.getAnimations()) {
          a.pause();
          a.currentTime = t;
        }
      await new Promise(requestAnimationFrame);
      await new Promise(requestAnimationFrame);
      const matrix = (selector) => {
        const m = new DOMMatrix(
          getComputedStyle(document.querySelector(selector)).transform,
        );
        return (Math.atan2(m.b, m.a) * 180) / Math.PI;
      };
      const stand = document
        .querySelector(".scale-stand")
        .getBoundingClientRect();
      return {
        beam: matrix(".scale-assembly"),
        left: matrix(".scale-left"),
        right: matrix(".scale-right"),
        stand: [stand.x, stand.y, stand.width, stand.height],
      };
    }, time);
  const stand = await page.locator(".scale-stand").boundingBox();
  const clip = {
    x: Math.round(stand.x + stand.width * 0.49),
    y: Math.round(stand.y + stand.height * 0.4),
    width: Math.round(stand.width * 0.02),
    height: Math.round(stand.height * 0.44),
  };
  const a = await sample(2000);
  const columnA = await page.screenshot({
    clip,
    path: test.info().outputPath("column-a.png"),
  });
  const b = await sample(6000);
  const columnB = await page.screenshot({
    clip,
    path: test.info().outputPath("column-b.png"),
  });
  // Sample inside the solid column, excluding transparent edges after responsive scaling.
  // Guard against filtered animated layers erasing part of the fixed column.
  expect(columnB.equals(columnA)).toBeTruthy();
  expect(a.beam).toBeGreaterThan(2.9);
  expect(b.beam).toBeLessThan(-2.9);
  expect(a.stand).toEqual(b.stand);
  expect(Math.abs(a.beam + a.left)).toBeLessThan(0.001);
  expect(Math.abs(a.beam + a.right)).toBeLessThan(0.001);
  await page
    .locator(".hero-object")
    .screenshot({ path: `${shotDir}/scales-left.png` });
  await sample(2000);
  await page
    .locator(".hero-object")
    .screenshot({ path: `${shotDir}/scales-right.png` });
  await expect(page.getByRole("button", { name: "모션 일시정지" })).toHaveCount(
    0,
  );
  await page.emulateMedia({ reducedMotion: "reduce" });
  await expect(page.locator(".scale-assembly")).toHaveCSS(
    "animation-name",
    "none",
  );
});
test("invite joins without email and accepted invite links to number entry", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/invite/test-invite");
  await expect(page.getByLabel("이메일")).toHaveCount(0);
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page.getByLabel("비밀번호 확인", { exact: true }).fill("0042");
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
  await page.getByLabel("사건 제목").fill("테스트 · 새 사건 접수");
  await page
    .getByLabel("무슨 일이 있었나요?")
    .fill("함께 구매한 물건을 어떻게 나눌지 의견이 다릅니다.");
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
test("statement confirm is reviewable, saves edits and enters courtroom", async ({
  page,
}) => {
  await authenticate(page);
  const state = await installApi(page);
  await page.goto("/cases/201/statement");
  await page
    .getByRole("textbox", { name: "사실 1" })
    .fill("확인한 구매 비용은 각 5만 원입니다.");
  await page.getByRole("button", { name: "진술서 제출하기" }).click();
  await expect(page.getByRole("dialog")).toBeVisible();
  expect(state.requests.some((r) => r.path.endsWith("/confirm"))).toBeFalsy();
  await page.getByRole("button", { name: "확인하고 제출" }).click();
  await expect(page).toHaveURL("/cases/201");
  expect(state.items[0].content).toBe("확인한 구매 비용은 각 5만 원입니다.");
  expect(state.confirmed).toBeTruthy();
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
test("verdict is announced before the sidebar repeats it, and can be skipped", async ({
  page,
}) => {
  await installApi(page);
  await page.goto("/cases/301/verdict");
  const reveal = page.getByRole("region", { name: "선고" });
  await expect(page.locator(".verdict-summary h2")).toBeHidden();
  await reveal.getByRole("button", { name: "바로 결과 보기" }).click();
  await expect(reveal.locator(".result strong")).toBeVisible();
  await expect(page.locator(".verdict-summary h2")).toBeVisible();
  await reveal.getByRole("button", { name: "판결 이유 읽기" }).click();
  await expect(page.locator("#judgment")).toBeInViewport();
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
