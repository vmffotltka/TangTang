import { chromium, expect } from "@playwright/test";
import { readFile, mkdir, writeFile } from "node:fs/promises";
import { resolve } from "node:path";

// Use freshly created demonstration accounts on an isolated local database.
// The JSON file holds API login responses and must never be committed.
const baseURL = process.env.PREVIEW_URL || "http://127.0.0.1:5175";
const accountFile = process.env.CAPTURE_ACCOUNTS;
if (!accountFile)
  throw new Error("Set CAPTURE_ACCOUNTS to the private account file.");
if (!["localhost", "127.0.0.1"].includes(new URL(baseURL).hostname))
  throw new Error("README capture is restricted to a local preview.");
const accounts = JSON.parse(await readFile(accountFile, "utf8"));
const output = resolve("../docs/screenshots");
const selected = new Set(
  (process.env.CAPTURE_ONLY || "").split(",").filter(Boolean),
);
const browser = await chromium.launch({
  channel: process.env.PW_CHANNEL || "chrome",
  args: ["--disable-gpu"],
});
const errors = [];
const captures = [];
await mkdir(output, { recursive: true });

async function context(identity, mobile = false) {
  const ctx = await browser.newContext({
    baseURL,
    viewport: mobile
      ? { width: 390, height: 844 }
      : { width: 1440, height: 1000 },
    reducedMotion: "reduce",
    deviceScaleFactor: 1,
  });
  if (identity)
    await ctx.addInitScript((session) => {
      localStorage.setItem("court.token", session.accessToken);
      localStorage.setItem("court.member", JSON.stringify(session.member));
      if (session.access) {
        localStorage.setItem("court.access", JSON.stringify(session.access));
        localStorage.setItem("court.entries", JSON.stringify([session.access]));
      }
    }, accounts[identity]);
  const page = await ctx.newPage();
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("response", (r) => {
    if (r.url().includes("/api/") && r.status() >= 400)
      errors.push(`${r.status()} ${new URL(r.url()).pathname}`);
  });
  return { ctx, page };
}

async function settle(page) {
  await page.waitForLoadState("networkidle");
  await page.evaluate(() => document.fonts.ready);
  // Reveal actual off-screen sections before taking a full-page screenshot.
  await page.evaluate(async () => {
    for (let y = 0; y < document.documentElement.scrollHeight; y += 650) {
      window.scrollTo(0, y);
      await new Promise((r) =>
        requestAnimationFrame(() => requestAnimationFrame(r)),
      );
    }
    window.scrollTo(0, 0);
  });
  await page.waitForTimeout(250);
  expect(
    await page.evaluate(
      () => document.documentElement.scrollWidth - innerWidth,
    ),
  ).toBeLessThanOrEqual(1);
}

/** 법정은 표지("재판 입장하기")부터 보이므로 들어가서 찍습니다. */
async function enterCourt(page) {
  const enter = page.getByRole("button", {
    name: "재판 입장하기",
    exact: true,
  });
  if (await enter.isVisible().catch(() => false)) await enter.click();
  await page.waitForTimeout(400);
}

async function shot(name, route, identity, options = {}) {
  if (selected.size && !selected.has(name)) return;
  const { ctx, page } = await context(identity, options.mobile);
  try {
    await page.goto(route);
    await expect(page.locator("h1").first()).toBeVisible();
    if (options.prepare) await options.prepare(page);
    await settle(page);
    if (options.locator)
      await page
        .locator(options.locator)
        .screenshot({ path: resolve(output, name) });
    else await page.screenshot({ path: resolve(output, name), fullPage: true });
    captures.push({
      file: name,
      route,
      viewport: page.viewportSize(),
      source: "local API",
    });
    console.log(`Captured ${name}`);
  } finally {
    await ctx.close();
  }
}

const caseId = accounts.plaintiff.case.caseId;
const consultationId = accounts.consultation.case.caseId;
try {
  await shot("01-home.png", "/", "plaintiff");
  await shot("01-home-mobile.png", "/", null, { mobile: true });
  await shot("02-cases.png", "/cases");
  await shot("03-case-new.png", "/cases/new", null, {
    // 한 단계씩 묻는 접수 화면 - 분야 · 사연을 넣고 사건 이름 단계에서 찍습니다.
    prepare: async (page) => {
      await page
        .getByRole("button", { name: accounts.plaintiff.case.category })
        .click();
      await page
        .getByLabel("무슨 일이 있었나요?", { exact: true })
        .fill(accounts.plaintiff.case.summary);
      await page.getByRole("button", { name: "다음", exact: true }).click();
      await page
        .getByLabel("사건 제목", { exact: true })
        .fill(accounts.plaintiff.case.title);
      await page.getByLabel("상대와의 관계 (선택)").fill("룸메이트");
    },
  });
  await shot("03-case-filed.png", `/cases/${caseId}/room`, "plaintiff");
  await shot("03-case-edit.png", `/cases/${caseId}/edit`, "plaintiff", {
    prepare: async (page) => {
      await expect(page.getByLabel("사건 제목", { exact: true })).toHaveValue(
        accounts.plaintiff.case.title,
      );
      await expect(page.getByLabel("상대와의 관계 (선택)")).toHaveValue(
        "룸메이트",
      );
    },
  });
  await shot("04-enter.png", "/enter");
  await shot("05-consult.png", `/cases/${caseId}/consult`, "plaintiff", {
    prepare: async (page) => {
      await expect(page.locator(".chat-message").first()).toBeVisible();
    },
  });
  await shot(
    "05-consultation-only.png",
    `/consultations/${consultationId}`,
    "consultation",
  );
  await shot("06-statement.png", `/cases/${caseId}/statement`, "plaintiff", {
    prepare: async (page) => {
      await expect(page.locator(".statement-item").first()).toBeVisible();
    },
  });
  await shot("07-court.png", "/cases/900004", null, { prepare: enterCourt });
  await shot("07-court-vote.png", "/cases/900003", "member", {
    prepare: async (page) => {
      await enterCourt(page);
      await expect(page.locator("#jury form")).toBeVisible();
      await page.getByRole("radio", { name: "화해 권고", exact: true }).check();
      await page
        .getByLabel("판단 이유", { exact: true })
        .fill(
          "예약 당시 합의한 내용을 확인하고 실제 손실을 함께 나누는 것이 합리적이라고 생각합니다.",
        );
    },
  });
  await shot("07-court-voted.png", "/cases/900003", "member", {
    prepare: async (page) => {
      await enterCourt(page);
      if (await page.locator("#jury form").count()) {
        await page
          .getByRole("radio", { name: "화해 권고", exact: true })
          .check();
        await page
          .getByLabel("판단 이유", { exact: true })
          .fill(
            "예약 당시 합의한 내용을 확인하고 실제 손실을 함께 나누는 것이 합리적이라고 생각합니다.",
          );
        await page
          .getByRole("button", { name: "배심원 의견 제출", exact: true })
          .click();
      }
      await expect(page.locator(".my-vote")).toBeVisible();
    },
  });
  await shot("08-verdict.png", "/cases/900001/verdict");
  await shot("08-verdict-document.png", "/cases/900001/verdict", null, {
    locator: ".judgment-document",
  });
  await shot("08-verdict-mobile.png", "/cases/900001/verdict", null, {
    mobile: true,
  });
  await shot(
    "09-precedents.png",
    "/precedents?q=" + encodeURIComponent("공동 구매"),
  );
  await shot(
    "09-legal-search.png",
    "/precedents?tab=laws&lq=" +
      encodeURIComponent("층간소음 때문에 잠을 잘 수 없어요"),
    null,
    {
      prepare: async (page) => {
        await expect(page.locator(".law-list a").first()).toBeVisible();
      },
    },
  );
  await shot("10-rankings.png", "/rankings");
  await shot("11-mypage.png", "/me", "member");
  await shot("13-boards.png", "/boards");
  await shot("14-admin-dashboard.png", "/admin", "admin");
  expect(errors).toEqual([]);
  const previous = selected.size
    ? JSON.parse(
        await readFile(resolve(output, "capture-manifest.json"), "utf8"),
      ).captures.filter((item) => !selected.has(item.file))
    : [];
  await writeFile(
    resolve(output, "capture-manifest.json"),
    JSON.stringify(
      {
        capturedAt: new Date().toISOString(),
        note: "Fictional cases and capture accounts on an isolated local database; AI disabled; legal corpus snapshot 2026-12-11 (127 chunks), keyword search; no API mocks.",
        captures: [...previous, ...captures].sort((a, b) =>
          a.file.localeCompare(b.file),
        ),
      },
      null,
      2,
    ) + "\n",
  );
  console.log(
    `Verified ${captures.length} screenshots without browser/API errors.`,
  );
} finally {
  await browser.close();
}
