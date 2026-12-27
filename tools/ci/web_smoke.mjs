// Headless browser smoke check for the exported web build.
// Usage: node tools/ci/web_smoke.mjs <web-dir> <screenshot-path>
import { chromium } from "playwright";
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { extname, join, normalize, resolve } from "node:path";

const root = resolve(process.argv[2] ?? "build/web");
const screenshotPath = resolve(process.argv[3] ?? "artifacts/web-smoke.png");

const mime = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".wasm": "application/wasm",
  ".pck": "application/octet-stream",
  ".png": "image/png",
  ".json": "application/json",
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

await new Promise((resolveListen) => server.listen(0, "127.0.0.1", resolveListen));
const port = server.address().port;

const browser = await chromium.launch({
  args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"],
});
const page = await browser.newPage({ viewport: { width: 720, height: 1280 } });
const logs = [];
const errors = [];
page.on("console", (message) => logs.push(message.text()));
page.on("pageerror", (error) => errors.push(String(error)));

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

const canvas = await page.evaluate(() => {
  const c = document.querySelector("canvas");
  return c ? { width: c.width, height: c.height } : null;
});
await page.screenshot({ path: screenshotPath });

const loaded = logs.some((text) => text.includes("Glossary loaded")) || logs.some((text) => text.includes("Godot Engine"));
const badLogs = logs.filter((text) => /SCRIPT ERROR|Failed to load|ERROR:/.test(text));
const badErrors = errors.filter((text) => !/favicon/i.test(text));

await browser.close();
server.close();

const summary = { loaded, canvas, badLogs, badErrors, logs: logs.slice(0, 25) };
console.log(JSON.stringify(summary, null, 2));
if (!loaded || !canvas || badLogs.length > 0 || badErrors.length > 0) {
  process.exit(1);
}
