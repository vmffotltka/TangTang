import { chromium } from "@playwright/test";
const browser = await chromium.launch({
  channel: "chrome",
  headless: true,
  args: ["--disable-gpu"],
});
const page = await browser.newPage({ viewport: { width: 1440, height: 1000 } });
const errors = [];
page.on("pageerror", (e) => errors.push(e.message));
await page.goto("http://127.0.0.1:5173");
await page.locator(".hero-object").waitFor();
await page.waitForFunction(
  () => !document.querySelector(".route-enter-active"),
);
await page.evaluate(async () => {
  await Promise.all(
    document
      .getAnimations()
      .filter((a) => Number.isFinite(a.effect.getTiming().iterations))
      .map((a) => a.finished.catch(() => {})),
  );
  await document.fonts.ready;
  await Promise.all(
    [...document.images].map((i) => i.decode().catch(() => {})),
  );
  document.querySelectorAll(".justice-scales *").forEach((el) =>
    el.getAnimations().forEach((a) => {
      a.pause();
      a.currentTime = 2000;
    }),
  );
});
await page.screenshot({
  path: "../docs/upgrade/screenshots/home-desktop-initial.png",
});
await page
  .locator(".justice-scales")
  .screenshot({ path: "../docs/upgrade/screenshots/scales-initial.png" });
await page.setViewportSize({ width: 390, height: 844 });
await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
await page.screenshot({
  path: "../docs/upgrade/screenshots/home-mobile-initial.png",
});
console.log(
  JSON.stringify({
    errors,
    title: await page.title(),
    overflow: await page.evaluate(
      () => document.documentElement.scrollWidth > innerWidth,
    ),
  }),
);
await browser.close();
