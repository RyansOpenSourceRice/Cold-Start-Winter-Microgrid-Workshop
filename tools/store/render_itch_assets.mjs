// Renders every itch.io store and promo image for Cold Start: Winter Microgrid Workshop
// from real gameplay screenshots and the game's palette.
//
// Usage: node tools/store/render_itch_assets.mjs [output-dir]
// Default output directory: artifacts/itch (gitignored).
//
// Requires the Playwright install from tools/ci (npm ci in tools/ci, then
// npx playwright install chromium). See tools/store/README.md.
import { chromium } from "../ci/node_modules/playwright/index.mjs";
import { mkdir, readFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(here, "..", "..");
const outDir = resolve(process.argv[2] ?? join(repoRoot, "artifacts", "itch"));
await mkdir(outDir, { recursive: true });

async function dataUri(name) {
  const buf = await readFile(join(here, "sources", name));
  return "data:image/png;base64," + buf.toString("base64");
}

const shotIntro = await dataUri("first-light-intro.png");
const shotFirst = await dataUri("first-light-complete.png");
const shotDeep = await dataUri("deep-microgrid.png");

function snowDots(count, seed, maxW, maxH, maxR = 5) {
  let s = seed;
  const rnd = () => {
    s = (s * 1103515245 + 12345) % 2147483648;
    return s / 2147483648;
  };
  let out = "";
  for (let i = 0; i < count; i++) {
    const x = (rnd() * maxW).toFixed(1);
    const y = (rnd() * maxH).toFixed(1);
    const r = (1 + rnd() * maxR).toFixed(1);
    const o = (0.12 + rnd() * 0.32).toFixed(2);
    out += `<span class="snow" style="left:${x}px;top:${y}px;width:${r}px;height:${r}px;opacity:${o}"></span>`;
  }
  return out;
}

function keyArt({
  w,
  h,
  h1Size,
  overlineSize,
  tagSize,
  tagWidth,
  left,
  top,
  pills,
  artCss,
  artHtml,
  snowCount,
  seed,
  titleLines,
}) {
  return `<!doctype html><html><head><meta charset="utf-8"><style>
  * { box-sizing: border-box; }
  body { margin:0; width:${w}px; height:${h}px; overflow:hidden; position:relative;
    background: radial-gradient(${Math.round(w * 0.46)}px ${Math.round(h * 0.85)}px at 82% 44%, #22415f 0%, rgba(34,65,95,0) 70%),
                linear-gradient(128deg, #0b1220 0%, #102037 52%, #16283f 100%);
    font-family: "DejaVu Sans", "Segoe UI", Arial, sans-serif; color:#e7f0f9; }
  .grid { position:absolute; inset:0;
    background-image: linear-gradient(rgba(159,196,230,.055) 1.5px, transparent 1.5px),
                      linear-gradient(90deg, rgba(159,196,230,.055) 1.5px, transparent 1.5px);
    background-size: ${Math.round(h / 12)}px ${Math.round(h / 12)}px; }
  .snow { position:absolute; border-radius:50%; background:#e7f0f9; }
  .left { position:absolute; left:${left}px; top:${top}px; width:${Math.round(w * 0.54)}px; z-index:3; }
  .overline { font-size:${overlineSize}px; letter-spacing:${Math.round(overlineSize * 0.15)}px; font-weight:700; color:#9fc4e6; }
  h1 { margin:${Math.round(h * 0.025)}px 0 0; font-size:${h1Size}px; line-height:1.0; font-weight:800; letter-spacing:-${Math.round(h1Size * 0.018)}px; color:#e7f0f9; }
  h1 .amber { color:#f7c948; }
  .tag { margin-top:${Math.round(h * 0.028)}px; font-size:${tagSize}px; line-height:1.32; color:#cfe2f4; max-width:${tagWidth}px; }
  .pills { margin-top:${Math.round(h * 0.035)}px; display:flex; gap:${Math.round(h * 0.022)}px; align-items:center; }
  .pill { padding:${Math.round(h * 0.016)}px ${Math.round(h * 0.032)}px; border-radius:999px; font-size:${pills}px; font-weight:700;
    background:rgba(27,44,69,.9); border:${Math.round(h * 0.004)}px solid #34557a; color:#e7f0f9; }
  .pill.warm { background:#f7c948; border-color:#f7c948; color:#0b1220; }
  .disclaimer { margin-top:${Math.round(h * 0.02)}px; font-size:${Math.round(pills * 0.86)}px; font-weight:600; color:#9fc4e6; }
  .art { position:absolute; right:${Math.round(w * 0.02)}px; top:${Math.round(h * 0.04)}px; width:${Math.round(w * 0.43)}px; height:${Math.round(h * 0.93)}px; z-index:2; }
  .glow { position:absolute; left:10%; top:6%; width:86%; height:86%; border-radius:50%;
    background: radial-gradient(circle, rgba(159,196,230,.28) 0%, rgba(159,196,230,0) 68%); }
  .phone { position:absolute; border-radius:${Math.round(h * 0.055)}px; overflow:hidden; border:${Math.max(2, Math.round(h * 0.005))}px solid rgba(159,196,230,.55);
    box-shadow: 0 ${Math.round(h * 0.04)}px ${Math.round(h * 0.1)}px rgba(0,0,0,.55); background:#0b1220; }
  .phone img { display:block; width:100%; height:100%; object-fit:cover; }
  ${artCss}
  .snowline { position:absolute; left:0; right:0; bottom:0; height:${Math.round(h * 0.045)}px; z-index:4;
    background: radial-gradient(${Math.round(w * 0.075)}px ${Math.round(h * 0.045)}px at 8% 100%, #e7f0f9 0 70%, transparent 72%),
                radial-gradient(${Math.round(w * 0.1)}px ${Math.round(h * 0.04)}px at 38% 100%, #e7f0f9 0 70%, transparent 72%),
                radial-gradient(${Math.round(w * 0.12)}px ${Math.round(h * 0.042)}px at 72% 100%, #e7f0f9 0 70%, transparent 72%),
                radial-gradient(${Math.round(w * 0.08)}px ${Math.round(h * 0.035)}px at 96% 100%, #e7f0f9 0 70%, transparent 72%);
    opacity:.88; }
</style></head><body>
  <div class="grid"></div>${snowDots(snowCount, seed, w, h)}
  <div class="left">
    <div class="overline">DEVS THAT JAM DTJ36 #33 – MODERN SIMULATION + WINTER</div>
    <h1>${titleLines}</h1>
    <div class="tag">Melt the snow by wiring a winter microgrid, one lever connector at a time.</div>
    <div class="pills"><div class="pill warm">Play in browser</div><div class="pill">3 phases + 4 deep dives</div><div class="pill">4–10 min</div></div>
    <div class="disclaimer">Training aid, not electrical code</div>
  </div>
  <div class="art">${artHtml}</div>
  <div class="snowline"></div>
</body></html>`;
}

// 1. Page banner: 1920 x 600 (itch displays it at most 960 wide, 300 high).
const bannerHtml = keyArt({
  w: 1920,
  h: 600,
  h1Size: 80,
  overlineSize: 21,
  tagSize: 27,
  tagWidth: 650,
  left: 92,
  top: 44,
  pills: 20,
  snowCount: 46,
  seed: 7,
  titleLines: 'Cold Start:<br><span class="amber">Winter Microgrid</span><br>Workshop',
  artCss: `.p1 { width:300px; height:534px; left:86px; top:14px; transform:rotate(-5deg); z-index:2; }
           .p2 { width:270px; height:480px; left:398px; top:58px; transform:rotate(4.5deg); z-index:3; }
           .p3 { width:190px; height:338px; left:642px; top:196px; transform:rotate(-2deg); z-index:1; opacity:.95; }`,
  artHtml:
    '<div class="glow"></div><div class="phone p3"><img src="' + shotIntro + '"></div><div class="phone p1"><img src="' + shotFirst + '"></div><div class="phone p2"><img src="' + shotDeep + '"></div>',
});

// 2. Store page background (light frost theme): 1920 x 1080.
const frostBackgroundHtml = `<!doctype html><html><head><meta charset="utf-8"><style>
  * { box-sizing:border-box; }
  body { margin:0; width:1920px; height:1080px; overflow:hidden; position:relative;
    background: linear-gradient(158deg, #e9f2fa 0%, #dce8f3 46%, #f7fbff 100%); }
  .grid { position:absolute; inset:0;
    background-image: linear-gradient(rgba(110,150,190,.12) 1px, transparent 1px),
                      linear-gradient(90deg, rgba(110,150,190,.12) 1px, transparent 1px);
    background-size: 96px 96px; }
  .cells { position:absolute; inset:0;
    background-image: linear-gradient(90deg, transparent 16px, rgba(110,150,190,.12) 16px, rgba(110,150,190,.12) 19px, transparent 19px),
                      linear-gradient(0deg, transparent 16px, rgba(110,150,190,.12) 16px, rgba(110,150,190,.12) 19px, transparent 19px);
    background-size: 288px 192px; opacity:.55; }
  .glow { position:absolute; border-radius:50%; filter: blur(2px); background: radial-gradient(circle, rgba(255,255,255,.8) 0%, transparent 68%); }
  .g1 { width:1200px; height:900px; right:-220px; top:-300px; }
  .g2 { width:1000px; height:760px; left:-260px; bottom:-260px; }
  svg.traces { position:absolute; inset:0; width:1920px; height:1080px; }
  .snow { position:absolute; border-radius:50%; background:#ffffff; }
  .drift { position:absolute; bottom:-140px; border-radius:50%; background:rgba(185,210,233,.55); filter: blur(6px); }
  .d1 { left:-160px; width:900px; height:360px; }
  .d2 { left:520px; width:820px; height:300px; bottom:-170px; }
  .d3 { right:-180px; width:980px; height:380px; bottom:-180px; }
  .sheen { position:absolute; inset:0;
    background: linear-gradient(118deg, rgba(255,255,255,0) 38%, rgba(255,255,255,.34) 50%, rgba(255,255,255,0) 62%); }
</style></head><body>
  <div class="grid"></div><div class="cells"></div>
  <div class="glow g1"></div><div class="glow g2"></div>
  <svg class="traces" viewBox="0 0 1920 1080" fill="none">
    <g stroke="#7ba3c9" stroke-opacity="0.38" stroke-width="4" stroke-linejoin="round" stroke-linecap="round">
      <path d="M-20 210 H240 V420 H520"/>
      <path d="M520 420 V700 H760 V1080"/>
      <path d="M1500 -20 V190 H1740 V400 H1960"/>
      <path d="M1500 190 H1240 V520 H980 V860"/>
      <path d="M240 420 H420 V560"/>
      <path d="M1740 400 V640 H1540 V900"/>
    </g>
    <g fill="#7ba3c9" fill-opacity="0.5">
      <circle cx="240" cy="210" r="10"/><circle cx="520" cy="420" r="12"/><circle cx="760" cy="700" r="10"/>
      <circle cx="1740" cy="190" r="11"/><circle cx="1500" cy="190" r="12"/><circle cx="1240" cy="520" r="10"/>
      <circle cx="980" cy="860" r="11"/><circle cx="1540" cy="640" r="10"/><circle cx="420" cy="560" r="8"/>
    </g>
  </svg>
  ${snowDots(90, 23, 1920, 1080, 4)}
  <div class="drift d1"></div><div class="drift d2"></div><div class="drift d3"></div>
  <div class="sheen"></div>
</body></html>`;

// 3. Embedded background image: 1920 x 1080, base colour #0b1220 (the night board).
const embedBackgroundHtml = `<!doctype html><html><head><meta charset="utf-8"><style>
  body { margin:0; width:1920px; height:1080px; overflow:hidden; position:relative;
    background: radial-gradient(1300px 900px at 50% 42%, #0e1a2c 0%, #0b1220 64%); }
  .grid { position:absolute; inset:0;
    background-image: linear-gradient(rgba(159,196,230,.035) 1px, transparent 1px),
                      linear-gradient(90deg, rgba(159,196,230,.035) 1px, transparent 1px);
    background-size: 64px 64px; }
  .snow { position:absolute; border-radius:50%; background:#e7f0f9; }
  .vignette { position:absolute; inset:0; box-shadow: inset 0 0 220px 60px rgba(4,8,15,.55); }
  .drift { position:absolute; left:-120px; right:-120px; bottom:-170px; height:260px; border-radius:50%;
    background: rgba(159,196,230,.06); filter: blur(8px); }
</style></head><body>
  <div class="grid"></div>${snowDots(44, 31, 1920, 1080, 3.2)}
  <div class="drift"></div>
  <div class="vignette"></div>
</body></html>`;

// 4. Social media image: 1200 x 630.
const socialHtml = keyArt({
  w: 1200,
  h: 630,
  h1Size: 66,
  overlineSize: 15,
  tagSize: 21,
  tagWidth: 540,
  left: 60,
  top: 46,
  pills: 16,
  snowCount: 30,
  seed: 11,
  titleLines: 'Cold Start:<br><span class="amber">Winter Microgrid</span><br>Workshop',
  artCss: `.p1 { width:236px; height:420px; left:16px; top:36px; transform:rotate(-5deg); z-index:2; }
           .p2 { width:214px; height:380px; left:214px; top:92px; transform:rotate(5deg); z-index:3; }`,
  artHtml:
    '<div class="glow"></div><div class="phone p1"><img src="' + shotFirst + '"></div><div class="phone p2"><img src="' + shotDeep + '"></div>',
});

// 5. Wide cover: 2520 x 1080 (exactly 21:9).
const wideCoverHtml = keyArt({
  w: 2520,
  h: 1080,
  h1Size: 124,
  overlineSize: 28,
  tagSize: 38,
  tagWidth: 950,
  left: 110,
  top: 84,
  pills: 26,
  snowCount: 66,
  seed: 5,
  titleLines: 'Cold Start:<br><span class="amber">Winter Microgrid</span><br>Workshop',
  artCss: `.p1 { width:392px; height:697px; left:40px; top:44px; transform:rotate(-5deg); z-index:2; }
           .p2 { width:352px; height:626px; left:414px; top:140px; transform:rotate(5deg); z-index:3; }
           .p3 { width:252px; height:448px; left:760px; top:340px; transform:rotate(-2deg); z-index:1; }`,
  artHtml:
    '<div class="glow"></div><div class="phone p3"><img src="' + shotIntro + '"></div><div class="phone p1"><img src="' + shotFirst + '"></div><div class="phone p2"><img src="' + shotDeep + '"></div>',
});

const snowflakeSvg = (size, stroke, amber) => `<svg width="${size}" height="${size}" viewBox="0 0 200 200" fill="none">
  <g stroke="${stroke}" stroke-width="11" stroke-linecap="round" stroke-linejoin="round">
    <g id="arm">
      <line x1="100" y1="100" x2="100" y2="22"/>
      <line x1="100" y1="52" x2="80" y2="34"/>
      <line x1="100" y1="52" x2="120" y2="34"/>
      <line x1="100" y1="76" x2="85" y2="62"/>
      <line x1="100" y1="76" x2="115" y2="62"/>
    </g>
    <use href="#arm" transform="rotate(60 100 100)"/>
    <use href="#arm" transform="rotate(120 100 100)"/>
    <use href="#arm" transform="rotate(180 100 100)"/>
    <use href="#arm" transform="rotate(240 100 100)"/>
    <use href="#arm" transform="rotate(300 100 100)"/>
  </g>
  <circle cx="100" cy="100" r="22" fill="${amber}" stroke="#0b1220" stroke-width="7"/>
  <rect x="93" y="91" width="14" height="18" rx="4" fill="#3a2a12"/>
</svg>`;

// 6. Favicon: 512 x 512 square. A snowflake with an amber lever-connector port in the middle.
const faviconHtml = `<!doctype html><html><head><meta charset="utf-8"><style>
  body { margin:0; width:512px; height:512px; overflow:hidden; position:relative;
    background: radial-gradient(340px 300px at 50% 42%, #1c3350 0%, #0b1220 72%); }
  .grid { position:absolute; inset:0;
    background-image: linear-gradient(rgba(159,196,230,.08) 2px, transparent 2px), linear-gradient(90deg, rgba(159,196,230,.08) 2px, transparent 2px);
    background-size: 64px 64px; }
  .mark { position:absolute; left:86px; top:70px; }
</style></head><body>
  <div class="grid"></div>
  <div class="mark">${snowflakeSvg(340, "#e7f0f9", "#f7c948")}</div>
</body></html>`;

// 7. Logo: 1600 x 420 transparent PNG, horizontal lockup, dark stroke so it reads on light and dark pages.
const logoSvgMark = `<svg width="320" height="320" viewBox="0 0 320 320" fill="none">
  <rect x="6" y="6" width="308" height="308" rx="76" fill="#0b1220" stroke="#34557a" stroke-width="12"/>
  <rect x="24" y="24" width="272" height="272" rx="60" stroke="#9fc4e6" stroke-opacity="0.28" stroke-width="3"/>
  <g transform="translate(60 56)">${snowflakeSvg(200, "#e7f0f9", "#f7c948")}</g>
</svg>`;

const logoHtml = `<!doctype html><html><head><meta charset="utf-8"><style>
  html, body { margin:0; background:transparent; }
  body { width:1600px; height:420px; overflow:hidden; font-family:"DejaVu Sans","Segoe UI",Arial,sans-serif; }
  .wrap { display:flex; align-items:center; gap:44px; padding:34px 40px; width:1600px; height:420px; box-sizing:border-box; }
  .text { display:flex; flex-direction:column; justify-content:center; }
  .line1 { font-size:124px; line-height:0.98; font-weight:800; letter-spacing:-2px; color:#e7f0f9; -webkit-text-stroke:12px #0b1220; paint-order:stroke fill; }
  .line1 .amber { color:#f7c948; }
  .line2 { margin-top:10px; font-size:47px; line-height:1.05; font-weight:700; letter-spacing:4px; color:#9fc4e6; -webkit-text-stroke:9px #0b1220; paint-order:stroke fill; }
  .bar { margin-top:14px; width:220px; height:10px; border-radius:5px; background:#f7c948; box-shadow:0 0 0 4px #0b1220; }
</style></head><body>
  <div class="wrap">
    <div class="mark">${logoSvgMark}</div>
    <div class="text">
      <div class="line1">Cold <span class="amber">Start</span></div>
      <div class="line2">WINTER MICROGRID WORKSHOP</div>
      <div class="bar"></div>
    </div>
  </div>
</body></html>`;

const browser = await chromium.launch({
  args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"],
});
const page = await browser.newPage({ viewport: { width: 1200, height: 630 }, deviceScaleFactor: 1 });

async function render(html, width, height, filename, omitBackground = false) {
  await page.setViewportSize({ width, height });
  await page.setContent(html, { waitUntil: "load" });
  await page.waitForTimeout(350);
  await page.screenshot({ path: join(outDir, filename), omitBackground });
  console.log(`wrote ${join(outDir, filename)} (${width} x ${height})`);
}

await render(bannerHtml, 1920, 600, "itch-banner.png");
await render(frostBackgroundHtml, 1920, 1080, "itch-background-frost.png");
await render(embedBackgroundHtml, 1920, 1080, "itch-embed-bg.png");
await render(socialHtml, 1200, 630, "itch-social-1200x630.png");
await render(faviconHtml, 512, 512, "itch-favicon-512.png");
await render(wideCoverHtml, 2520, 1080, "itch-wide-cover-2520x1080.png");
await render(logoHtml, 1600, 420, "itch-logo-1600x420.png", true);

await browser.close();
