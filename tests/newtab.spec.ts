import { test as base, expect, chromium, type BrowserContext } from "@playwright/test";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const root = path.resolve(__dirname, "..");
const fixtureTheme = path.join(__dirname, "fixtures", "theme.css");

// Load a copy of extension/ so the test never touches a real theme.css.
function copyExtension(withTheme: boolean): string {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "omarchy-newtab-"));
  fs.cpSync(path.join(root, "extension"), dir, { recursive: true });
  fs.rmSync(path.join(dir, "theme.css"), { force: true });
  if (withTheme) fs.copyFileSync(fixtureTheme, path.join(dir, "theme.css"));
  return dir;
}

async function launch(extensionDir: string): Promise<BrowserContext> {
  return chromium.launchPersistentContext("", {
    // The full Chromium build; the headless shell can't load extensions.
    channel: "chromium",
    locale: "en-US",
    timezoneId: "UTC",
    viewport: { width: 1280, height: 720 },
    args: [
      `--disable-extensions-except=${extensionDir}`,
      `--load-extension=${extensionDir}`,
    ],
  });
}

function readVar(css: string, name: string): string {
  const match = css.match(new RegExp(`${name}:\\s*([^;]+);`));
  if (!match) throw new Error(`${name} not found`);
  return match[1].trim();
}

function hexToRgb(hex: string): string {
  const n = parseInt(hex.slice(1), 16);
  return `rgb(${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255})`;
}

const test = base.extend<{ themed: boolean; context: BrowserContext }>({
  themed: [true, { option: true }],
  context: async ({ themed }, use) => {
    const dir = copyExtension(themed);
    const context = await launch(dir);
    await use(context);
    await context.close();
    fs.rmSync(dir, { recursive: true, force: true });
  },
});

async function openNewTab(context: BrowserContext) {
  const page = await context.newPage();
  await page.goto("chrome://newtab/");
  await expect(page).toHaveURL(/^chrome-extension:\/\/[a-p]{32}\/newtab\.html$/);
  return page;
}

test.describe("with a delivered theme", () => {
  test("replaces the new tab page and is titled New Tab", async ({ context }) => {
    const page = await openNewTab(context);
    await expect(page).toHaveTitle("New Tab");
  });

  test("uses the theme's colors", async ({ context }) => {
    const css = fs.readFileSync(fixtureTheme, "utf8");
    const page = await openNewTab(context);
    const bg = await page.evaluate(() => getComputedStyle(document.documentElement).backgroundColor);
    const fg = await page.evaluate(() => getComputedStyle(document.getElementById("time")!).color);
    expect(bg).toBe(hexToRgb(readVar(css, "--nt-bg")));
    expect(fg).toBe(hexToRgb(readVar(css, "--nt-fg")));
    const scheme = await page.evaluate(() => getComputedStyle(document.documentElement).colorScheme);
    expect(scheme).toBe("dark");
  });

  test("colors apply without scripts", async ({ context }) => {
    const css = fs.readFileSync(fixtureTheme, "utf8");
    const page = await context.newPage();
    await page.route("**/newtab.js", (route) => route.abort());
    await page.goto("chrome://newtab/");
    const bg = await page.evaluate(() => getComputedStyle(document.documentElement).backgroundColor);
    expect(bg).toBe(hexToRgb(readVar(css, "--nt-bg")));
  });

  test("shows only the time and date, time largest", async ({ context }) => {
    await context.clock.install({ time: new Date("2026-12-09T14:05:30Z") });
    const page = await openNewTab(context);
    await expect(page.locator("#time")).toHaveText("2:05 PM");
    await expect(page.locator("#date")).toHaveText("Wednesday, December 9");
    await expect(page.locator("body")).toHaveText(/^\s*2:05 PM\s*Wednesday, December 9\s*$/);
    const [timeSize, dateSize] = await page.evaluate(() =>
      ["time", "date"].map((id) => parseFloat(getComputedStyle(document.getElementById(id)!).fontSize)),
    );
    expect(timeSize).toBeGreaterThan(dateSize);
    await page.screenshot({ path: path.join(root, "docs", "newtab-themed.png") });
  });

  test("the clock advances at the minute and the date at midnight", async ({ context }) => {
    await context.clock.install({ time: new Date("2026-12-09T23:58:59Z") });
    const page = await openNewTab(context);
    await expect(page.locator("#time")).toHaveText("11:58 PM");
    await page.clock.runFor(1000);
    await expect(page.locator("#time")).toHaveText("11:59 PM");
    await expect(page.locator("#date")).toHaveText("Wednesday, December 9");
    await page.clock.runFor(60_000);
    await expect(page.locator("#time")).toHaveText("12:00 AM");
    await expect(page.locator("#date")).toHaveText("Thursday, December 10");
  });

  test("nothing on the page is focusable", async ({ context }) => {
    const page = await openNewTab(context);
    const focusable = await page.evaluate(() =>
      [...document.querySelectorAll<HTMLElement>("*")]
        .filter((el) => el.tabIndex >= 0 || el.isContentEditable)
        .map((el) => el.tagName),
    );
    expect(focusable).toEqual([]);
    await page.keyboard.press("Tab");
    expect(await page.evaluate(() => document.activeElement === document.body)).toBe(true);
  });

  test("makes no requests outside the extension", async ({ context }) => {
    const urls: string[] = [];
    context.on("request", (req) => urls.push(req.url()));
    const page = await openNewTab(context);
    await page.waitForLoadState("networkidle");
    const outside = urls.filter((u) => !u.startsWith("chrome-extension://") && u !== "chrome://newtab/");
    expect(urls.length).toBeGreaterThan(0);
    expect(outside).toEqual([]);
  });
});

test.describe("without a theme", () => {
  test.use({ themed: false });

  test("falls back to a readable dark palette", async ({ context }) => {
    await context.clock.install({ time: new Date("2026-12-09T14:05:30Z") });
    const page = await openNewTab(context);
    const [bg, fg] = await page.evaluate(() => [
      getComputedStyle(document.documentElement).backgroundColor,
      getComputedStyle(document.getElementById("time")!).color,
    ]);
    const lum = (rgb: string) => {
      const [r, g, b] = rgb.match(/\d+/g)!.map(Number);
      return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;
    };
    expect(lum(bg)).toBeLessThan(0.2);
    expect(lum(fg) - lum(bg)).toBeGreaterThan(0.5);
    await expect(page.locator("#time")).toBeVisible();
    await expect(page.locator("#date")).toBeVisible();
    await page.screenshot({ path: path.join(root, "docs", "newtab-fallback.png") });
  });
});
