import { test, expect } from "@playwright/test";
import { installApi, settle } from "./api-fixture.js";

test("standalone consultation starts privately, resumes by PIN and keeps finished history", async ({
  page,
}) => {
  const state = await installApi(page);
  await page.goto("/");
  await page
    .locator(".hero-actions")
    .getByRole("link", { name: "AI 변호사 상담" })
    .click();
  await page.getByRole("button", { name: "돈", exact: true }).click();
  await page
    .getByLabel("어떤 도움이 필요한가요?", { exact: true })
    .fill("계약서를 검토하기 전에 정리할 내용을 알고 싶습니다.");
  await page.getByRole("button", { name: "다음" }).click();
  await page
    .getByLabel("상담 제목", { exact: true })
    .fill("계약 내용을 확인하고 싶어요");
  await page.getByRole("button", { name: "다음" }).click();
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page.getByLabel("비밀번호 확인", { exact: true }).fill("0042");
  await page.getByRole("button", { name: "비공개 상담 시작하기" }).click();
  await expect(page).toHaveURL("/consultations/201");
  await expect(page.getByLabel("내 상담 입장번호")).toBeVisible();
  await expect(
    page.getByRole("button", { name: "진술서 초안 만들기" }),
  ).toHaveCount(0);
  await expect(page.getByLabel("초대 링크", { exact: true })).toHaveCount(0);
  await page
    .getByRole("textbox", { name: "상담 메시지" })
    .fill("검토에 필요한 자료는 무엇인가요?");
  await page.getByRole("button", { name: "메시지 보내기" }).click();
  await expect(page.locator(".chat-message")).toHaveCount(2);
  await settle(page);
  await page.evaluate(() => {
    document.activeElement?.blur();
    window.scrollTo({ top: 0, behavior: "instant" });
  });
  await page.screenshot({
    path: "../docs/upgrade/screenshots/standalone-consult-desktop-fixture.png",
  });
  await page.setViewportSize({ width: 390, height: 844 });
  await page.evaluate(() => {
    document.activeElement?.blur();
    window.scrollTo({ top: 0, behavior: "instant" });
  });
  await settle(page);
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth - innerWidth,
    ),
  ).toBeLessThanOrEqual(1);
  await page.screenshot({
    path: "../docs/upgrade/screenshots/standalone-consult-mobile-fixture.png",
    fullPage: true,
  });
  await page.getByRole("button", { name: "메뉴 열기", exact: true }).click();
  await page
    .getByRole("navigation", { name: "모바일 메뉴" })
    .getByRole("button", { name: "로그아웃", exact: true })
    .click();
  await page.goto("/enter");
  await page.getByLabel("입장번호", { exact: true }).fill("1234567890");
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page.getByRole("button", { name: "입장하기", exact: true }).click();
  await expect(page).toHaveURL("/consultations/201");
  await expect(page.locator(".chat-message")).toHaveCount(2);
  await page.getByRole("button", { name: "상담 종료", exact: true }).click();
  await page
    .getByRole("dialog")
    .getByRole("button", { name: "취소", exact: true })
    .click();
  expect(
    state.requests.some((r) => r.path.endsWith("/consult/complete")),
  ).toBeFalsy();
  await page.getByRole("button", { name: "상담 종료", exact: true }).click();
  await page
    .getByRole("button", { name: "상담 종료하기", exact: true })
    .click();
  await expect(page.getByRole("textbox", { name: "상담 메시지" })).toHaveCount(
    0,
  );
  await expect(page.locator(".chat-message")).toHaveCount(2);
  await page.goto("/my-cases");
  await page.getByRole("button", { name: /종료된 기록/ }).click();
  await page.getByRole("link", { name: /계약 내용을 확인하고 싶어요/ }).click();
  await expect(page).toHaveURL("/consultations/201");
});

test("recent ended public card opens the verdict and document header stays concise", async ({
  page,
}) => {
  await installApi(page, { activeCases: [] });
  await page.goto("/");
  const card = page
    .locator("#public-cases .case-card")
    .filter({ hasText: "재판 종료" });
  await expect(card).toHaveCount(1);
  await card.click();
  await expect(page).toHaveURL("/cases/301/verdict");
  await expect(page.locator(".judgment-heading")).toContainText("판결문");
  await expect(page.locator(".judgment-heading")).not.toContainText("탕탕");
  await page.goto("/cases");
  await page.getByRole("button", { name: "재판 종료", exact: true }).click();
  await expect(page.locator(".case-card")).toHaveCount(1);
  await expect(page.locator(".status-badge")).toHaveText("재판 종료");
});
