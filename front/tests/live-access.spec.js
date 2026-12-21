import { test, expect } from "@playwright/test";
import { mkdir } from "node:fs/promises";
import { settle } from "./api-fixture.js";
test.skip(
  process.env.LIVE_API !== "1",
  "Opt in against the isolated local preview API.",
);

test("real API: email-free creation, separate invite identity, fresh-browser reentry", async ({
  page,
  browser,
}) => {
  await page.goto("/cases/new");
  await expect(page.getByLabel("이메일")).toHaveCount(0);
  await page.getByRole("button", { name: "생활", exact: true }).click();
  await page
    .getByLabel("무슨 일이 있었나요?")
    .fill("로컬 검증용 가상 사건입니다. 공동 구매한 물품을 정산하려고 합니다.");
  await page.getByRole("button", { name: "다음" }).click();
  await page
    .getByLabel("사건 제목")
    .fill("브라우저 검증 · 공동 구매 물품의 정산");
  await page.getByRole("button", { name: "다음" }).click();
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page.getByLabel("비밀번호 확인", { exact: true }).fill("0042");
  await page.getByRole("button", { name: "사건 접수하기" }).click();
  await expect(page).toHaveURL(/\/cases\/\d+\/room$/);
  const room = new URL(page.url()).pathname;
  const number = (
    await page.locator(".access-receipt strong").innerText()
  ).replace(/\s/g, "");
  const invite = await page
    .getByLabel("초대 링크", { exact: true })
    .inputValue();
  expect(number).toMatch(/^\d{10}$/);
  const stored = await page.evaluate(() => JSON.stringify({ ...localStorage }));
  expect(stored).not.toContain("0042");

  const caseNo = (await page.locator(".access-receipt").innerText()).match(
    /[0-9]{4}가소[0-9]+/,
  )[0];
  await page.getByRole("link", { name: "내 재판", exact: true }).click();
  await expect(page).toHaveURL("/my-cases");
  await page
    .getByRole("link", { name: /브라우저 검증 · 공동 구매 물품의 정산/ })
    .first()
    .click();
  await expect(page).toHaveURL(new RegExp(room + "$"));
  const returning = await browser.newPage();
  await returning.goto("/login");
  await returning.getByRole("link", { name: "재판 번호로 로그인" }).click();
  await returning.getByLabel("입장번호", { exact: true }).fill(caseNo);
  await returning.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await returning
    .getByRole("button", { name: "입장하기", exact: true })
    .click();
  await expect(returning).toHaveURL(new RegExp(room + "$"));
  await expect(returning.locator(".access-receipt")).toContainText("원고");
  await returning.close();

  const defendant = await browser.newContext();
  const other = await defendant.newPage();
  await other.goto(invite);
  await other.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await other
    .getByRole("button", { name: "참여하고 AI 변호사 선임하기" })
    .click();
  await expect(other).toHaveURL(new RegExp(room + "$"));
  await expect(other.locator(".access-receipt")).toContainText("피고");
  expect(
    (await other.locator(".access-receipt strong").innerText()).replace(
      /\s/g,
      "",
    ),
  ).not.toBe(number);

  const fresh = await browser.newContext();
  const resumed = await fresh.newPage();
  await resumed.goto(new URL("/enter", test.info().project.use.baseURL).href);
  await resumed.getByLabel("입장번호", { exact: true }).fill(caseNo);
  await resumed.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await resumed.getByRole("button", { name: "입장하기", exact: true }).click();
  await expect(resumed.getByRole("alert")).toContainText("개인 입장번호");
  await resumed.getByLabel("입장번호", { exact: true }).fill(number);
  await resumed.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await resumed.getByRole("button", { name: "입장하기", exact: true }).click();
  await expect(resumed).toHaveURL(new RegExp(room + "$"));
  await expect(resumed.locator(".access-receipt")).toContainText("원고");
  await resumed
    .getByRole("link", { name: "AI 변호사 선임하기", exact: true })
    .click();
  await expect(
    resumed.getByRole("textbox", { name: "상담 메시지" }),
  ).toBeVisible();
  await resumed.goto(new URL("/enter", test.info().project.use.baseURL).href);
  const previousToken = await resumed.evaluate(() =>
    localStorage.getItem("court.token"),
  );
  await resumed.getByLabel("입장번호", { exact: true }).fill(number);
  await resumed.getByLabel("비밀번호 4자리", { exact: true }).fill("9999");
  await resumed.getByRole("button", { name: "입장하기", exact: true }).click();
  await expect(resumed.getByRole("alert")).toContainText("일치하지 않습니다");
  expect(
    await resumed.evaluate(() => localStorage.getItem("court.token")),
  ).toBe(previousToken);
  await defendant.close();
  await fresh.close();
});

test("real API: sample courtroom and responsive hero scene", async ({
  page,
}) => {
  const errors = [];
  page.on("pageerror", (error) => errors.push(error.message));
  await mkdir("../docs/upgrade/screenshots", { recursive: true });
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.goto("/");
  await expect(page.locator("#public-cases .case-card")).toHaveCount(3);
  await settle(page);
  await expect(page.locator(".hero-court")).toBeVisible();
  await page.screenshot({
    path: "../docs/upgrade/screenshots/home-live-desktop.png",
    fullPage: true,
  });
  await page.locator("#public-cases .case-card").first().click();
  await page.getByRole("button", { name: "재판 기록", exact: true }).click();
  await expect(
    page.getByRole("heading", { name: "양측의 진술" }),
  ).toBeVisible();
  await expect(page.locator(".statement-lines")).toHaveCount(2);
  await settle(page);
  await page.screenshot({
    path: "../docs/upgrade/screenshots/courtroom-sample.png",
    fullPage: true,
  });
  await page.goto("/cases/900001/verdict");
  await expect(
    page.getByRole("heading", { name: /공동 구매한 가전제품/ }),
  ).toBeVisible();
  for (const width of [390, 746]) {
    await page.setViewportSize({ width, height: 900 });
    await page.goto("/");
    await expect(page.locator("#public-cases .case-card")).toHaveCount(3);
    expect(
      await page.evaluate(
        () => document.documentElement.scrollWidth <= window.innerWidth,
      ),
    ).toBeTruthy();
    const scene = await page.locator(".hero-court").boundingBox();
    expect(scene.x).toBeGreaterThanOrEqual(0);
    expect(scene.x + scene.width).toBeLessThanOrEqual(width);
    await settle(page);
    await page.screenshot({
      path: `../docs/upgrade/screenshots/home-live-${width}.png`,
      fullPage: true,
    });
  }
  expect(errors).toEqual([]);
});
