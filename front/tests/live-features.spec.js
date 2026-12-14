import { test, expect } from "@playwright/test";
test.skip(
  process.env.LIVE_API !== "1",
  "Uses only newly created cases on the isolated local API.",
);

async function start(page, consultation = false) {
  await page.goto(consultation ? "/consultations/new" : "/cases/new");
  await page.getByRole("button", { name: "생활", exact: true }).click();
  await page
    .getByLabel(
      consultation ? "어떤 도움이 필요한가요?" : "무슨 일이 있었나요?",
      { exact: true },
    )
    .fill("자동화 검증용 가상 기록입니다. 실제 사용자의 사건과 관계없습니다.");
  await page.getByRole("button", { name: "다음" }).click();
  await page
    .getByLabel(consultation ? "상담 제목" : "사건 제목", { exact: true })
    .fill("기능 검증용 · 비공개 기록");
  await page.getByRole("button", { name: "다음" }).click();
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page.getByLabel("비밀번호 확인", { exact: true }).fill("0042");
  await page
    .getByRole("button", {
      name: consultation ? "비공개 상담 시작하기" : "사건 접수하기",
      exact: true,
    })
    .click();
  await expect(page).toHaveURL(
    consultation ? /\/consultations\/\d+$/ : /\/cases\/\d+\/room$/,
  );
  const number = (
    await page.locator(".access-receipt strong").innerText()
  ).replace(/\s/g, "");
  return { number, url: page.url() };
}

test("real API: creator can cancel deletion, then delete an unjoined case", async ({
  page,
}) => {
  const own = await start(page);
  await page.getByRole("button", { name: "재판 삭제", exact: true }).click();
  await page
    .getByRole("dialog")
    .getByRole("button", { name: "취소", exact: true })
    .click();
  await expect(page).toHaveURL(own.url);
  await page.getByRole("button", { name: "재판 삭제", exact: true }).click();
  await page
    .getByRole("dialog")
    .getByRole("button", { name: "삭제하기", exact: true })
    .click();
  await expect(page).toHaveURL("/");
  expect(
    await page.evaluate(() => localStorage.getItem("court.token")),
  ).toBeNull();
  expect(
    await page.evaluate(() => localStorage.getItem("court.entries")),
  ).not.toContain(own.number);
  await page.goto("/enter");
  await page.getByLabel("입장번호", { exact: true }).fill(own.number);
  await page.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
  await page.getByRole("button", { name: "입장하기", exact: true }).click();
  await expect(page.getByRole("alert")).toContainText("일치하지 않습니다");
});

test("real API: joined parties reject and then agree to close while preserving records", async ({
  page,
  browser,
}) => {
  test.setTimeout(60000);
  const own = await start(page);
  const invite = await page
    .getByLabel("초대 링크", { exact: true })
    .inputValue();
  const ctx = await browser.newContext();
  try {
    const other = await ctx.newPage();
    await other.goto(invite);
    await other.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
    await other.getByLabel("비밀번호 확인", { exact: true }).fill("0042");
    await other
      .getByRole("button", { name: "참여하고 AI 변호사 선임하기" })
      .click();
    await expect(other).toHaveURL(own.url);
    await page.reload();
    await expect(
      page.getByRole("button", { name: "재판 삭제", exact: true }),
    ).toHaveCount(0);
    await page
      .getByRole("button", { name: "재판 종료 요청", exact: true })
      .click();
    await page
      .getByRole("button", { name: "종료 요청하기", exact: true })
      .click();
    await expect(
      page.getByText("재판 종료를 요청했습니다.", { exact: false }),
    ).toBeVisible();
    await other.reload();
    await other
      .getByRole("button", { name: "계속 진행하기", exact: true })
      .click();
    await expect(other.getByRole("status")).toContainText(
      "종료 요청을 거절했습니다",
    );
    await page.reload();
    await page
      .getByRole("button", { name: "재판 종료 요청", exact: true })
      .click();
    await page
      .getByRole("button", { name: "종료 요청하기", exact: true })
      .click();
    await other.reload();
    await other
      .getByRole("button", { name: "종료에 동의", exact: true })
      .click();
    await other
      .getByRole("button", { name: "동의하고 종료", exact: true })
      .click();
    await expect(
      other.getByRole("heading", { name: "합의로 재판을 종료했습니다." }),
    ).toBeVisible();
    await page.reload();
    await expect(
      page.getByRole("heading", { name: "합의로 재판을 종료했습니다." }),
    ).toBeVisible();
    await page
      .getByRole("link", { name: "AI 변호사 상담", exact: true })
      .click();
    await expect(
      page.getByRole("textbox", { name: "상담 메시지" }),
    ).toHaveCount(0);
    await expect(
      page.getByRole("heading", { name: "AI 변호사 상담실", exact: true }),
    ).toBeVisible();
  } finally {
    await ctx.close();
  }
});

test("real API: standalone chat survives fresh-browser PIN reentry and completes", async ({
  page,
  browser,
}) => {
  test.setTimeout(60000);
  const own = await start(page, true);
  await expect(
    page.getByRole("button", { name: "진술서 초안 만들기" }),
  ).toHaveCount(0);
  await page
    .getByRole("textbox", { name: "상담 메시지" })
    .fill("구매 비용을 어떤 자료로 정리하면 될까요?");
  await page.getByRole("button", { name: "메시지 보내기" }).click();
  await expect(page.locator(".from-counsel .message-text")).not.toBeEmpty({
    timeout: 15000,
  });
  await expect(page.locator(".typing-cursor")).toHaveCount(0);
  const ctx = await browser.newContext();
  try {
    const fresh = await ctx.newPage();
    await fresh.goto(new URL("/enter", test.info().project.use.baseURL).href);
    await fresh.getByLabel("입장번호", { exact: true }).fill(own.number);
    await fresh.getByLabel("비밀번호 4자리", { exact: true }).fill("0042");
    await fresh.getByRole("button", { name: "입장하기", exact: true }).click();
    await expect(fresh).toHaveURL(own.url);
    await expect(fresh.locator(".chat-message")).toHaveCount(2);
    await fresh.getByRole("button", { name: "상담 종료", exact: true }).click();
    await fresh
      .getByRole("button", { name: "상담 종료하기", exact: true })
      .click();
    await expect(
      fresh.getByRole("textbox", { name: "상담 메시지" }),
    ).toHaveCount(0);
    await expect(fresh.locator(".chat-message")).toHaveCount(2);
    await page.reload();
    await expect(
      page.getByRole("textbox", { name: "상담 메시지" }),
    ).toHaveCount(0);
  } finally {
    await ctx.close();
  }
});
