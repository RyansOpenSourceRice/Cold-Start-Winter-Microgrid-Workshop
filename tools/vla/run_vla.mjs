// Scripted VLA (vision-language-action) interaction run against the exported web build.
// Simulates a player: taps known screen targets, waits for the game to respond, and
// records a screenshot after every action so each step can be reviewed visually.
// Usage: node tools/vla/run_vla.mjs <web-dir> <output-dir>
// Playwright is installed once for the CI tools (tools/ci); resolve it from there.
import { chromium } from "../ci/node_modules/playwright/index.mjs";
import { createServer } from "node:http";
import { createHash } from "node:crypto";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { extname, join, normalize, resolve } from "node:path";

const root = resolve(process.argv[2] ?? "build/web");
const outDir = resolve(process.argv[3] ?? "artifacts/vla");
await mkdir(outDir, { recursive: true });

const mime = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".wasm": "application/wasm",
  ".pck": "application/octet-stream",
  ".png": "image/png",
  ".json": "application/json",
  ".svg": "image/svg+xml",
};

const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url ?? "/", "http://127.0.0.1");
    const rel = url.pathname === "/" ? "/index.html" : url.pathname;
    const filePath = normalize(join(root, rel));
    if (!filePath.startsWith(root)) {
      res.writeHead(403).end("forbidden");
      return;
    }
    const data = await readFile(filePath);
    res.writeHead(200, {
      "Content-Type": mime[extname(filePath)] ?? "application/octet-stream",
      "Cache-Control": "no-store",
    });
    res.end(data);
  } catch {
    res.writeHead(404).end("not found");
  }
});
await new Promise((done) => server.listen(0, "127.0.0.1", done));
const port = server.address().port;

const browser = await chromium.launch({
  args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"],
});
const page = await browser.newPage({ viewport: { width: 720, height: 1280 } });
const logs = [];
const errors = [];
page.on("console", (message) => logs.push(message.text()));
page.on("pageerror", (error) => errors.push(String(error)));

const steps = [];
let index = 0;

async function capture(name) {
  index += 1;
  const label = `${String(index).padStart(2, "0")}-${name}.png`;
  const buffer = await page.screenshot({ path: join(outDir, label) });
  steps.push({ step: index, name, screenshot: label, sha256: createHash("sha256").update(buffer).digest("hex") });
}

async function act(action, x, y, waitMs, shotName) {
  if (action === "click") {
    await page.mouse.click(x, y);
  }
  await page.waitForTimeout(waitMs);
  await capture(shotName);
}

await page.goto(`http://127.0.0.1:${port}/index.html`, { waitUntil: "load" });
await page.waitForFunction(
  () => {
    const canvas = document.querySelector("canvas");
    return !!canvas && canvas.width > 0 && canvas.height > 0;
  },
  null,
  { timeout: 60000 },
);
await page.waitForTimeout(8000);
await capture("title");

// First Light: title -> intro -> board -> route bundled PV cable -> seat PV+ -> seat PV- -> thaw -> results.
await act("click", 360, 469, 900, "intro");
await act("click", 360, 793, 900, "board-start");
await act("click", 140, 297, 350, "panel-armed");
await act("click", 570, 267, 700, "cable-routed");
await act("click", 360, 560, 2200, "pv-pos-seated");
await act("click", 360, 715, 2200, "pv-neg-seated");
await page.waitForTimeout(11500);
await capture("snow-thawed");
await act("click", 595, 999, 900, "results");

const canvas = await page.evaluate(() => {
  const c = document.querySelector("canvas");
  return c ? { width: c.width, height: c.height } : null;
});

await browser.close();
server.close();

const hashes = new Set(steps.map((s) => s.sha256));
const loaded = logs.some((text) => text.includes("Glossary loaded")) || logs.some((text) => text.includes("Godot Engine"));
const badLogs = logs.filter((text) => /SCRIPT ERROR|Failed to load|ERROR:/.test(text));
const badErrors = errors.filter((text) => !/favicon/i.test(text));
const distinctScreens = hashes.size;
const ok = loaded && canvas?.width === 720 && canvas?.height === 1280 && badLogs.length === 0 && badErrors.length === 0 && distinctScreens >= 6;

const summary = {
  ok,
  canvas,
  distinctScreens,
  steps: steps.map((s) => ({ step: s.step, name: s.name, screenshot: s.screenshot })),
  badLogs,
  badErrors,
};
await writeFile(join(outDir, "vla-summary.json"), JSON.stringify(summary, null, 2) + "\n");
console.log(JSON.stringify(summary, null, 2));
if (!ok) {
  process.exit(1);
}
