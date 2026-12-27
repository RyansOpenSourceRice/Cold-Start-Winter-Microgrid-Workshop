// Scripted browser interaction E2E check of the whole exported web build.
// Functional runtime verification: plays every main lesson and every deep level with
// real mouse clicks/drags on the canvas, captures a screenshot after each action, and
// asserts the gameplay, unit formatting, house power state, and relevance-gating
// behaviour through a read-only state feed exposed only when the URL contains e2e=1.
// VLA evaluation is a separate action; see tools/vla/README.md.
// Usage: node tools/e2e/run_browser_e2e.mjs <web-dir> <output-dir>
import { chromium } from "../ci/node_modules/playwright/index.mjs";
import { createServer } from "node:http";
import { createHash } from "node:crypto";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { extname, join, normalize, resolve } from "node:path";

const root = resolve(process.argv[2] ?? "build/web");
const outDir = resolve(process.argv[3] ?? "artifacts/browser-e2e");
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
const failures = [];
const checks = [];
let audioFinal = null;

function check(ok, message) {
  checks.push({ ok, message });
  if (!ok) {
    failures.push(message);
    console.error("CHECK FAILED:", message);
  }
}

async function capture(name, levelId = "") {
  await page.waitForTimeout(140);
  index += 1;
  const label = `${String(index).padStart(2, "0")}-${name}.png`;
  const buffer = await page.screenshot({ path: join(outDir, label) });
  steps.push({
    step: index,
    name,
    level: levelId,
    screenshot: label,
    sha256: createHash("sha256").update(buffer).digest("hex"),
  });
}

async function snapshot() {
  return page.evaluate(() => window.__coldStartE2E || null);
}

async function waitSnap(predicate, label, timeoutMs = 45000) {
  const start = Date.now();
  let last = null;
  while (Date.now() - start < timeoutMs) {
    try {
      last = await snapshot();
    } catch {
      last = null;
    }
    if (last && predicate(last)) {
      return last;
    }
    await page.waitForTimeout(100);
  }
  const brief = last
    ? {
        screen: last.screen,
        level_id: last.level_id,
        step_index: last.step_index,
        step_action: last.step_action,
        completed: last.completed,
        all_thawed: last.all_thawed,
        animating: last.animating,
        camera_settled: last.camera_settled,
        buttons: last.buttons.map((b) => b.name || b.text),
        targets: last.board_targets.map((t) => t.id),
        last_error: last.last_error,
      }
    : null;
  throw new Error(`timeout waiting for ${label}; last=${JSON.stringify(brief)}`);
}

function buttonRect(snap, { name = "", text = "" }) {
  let found = snap.buttons.find((b) => name && b.name === name);
  if (!found && text) {
    found = snap.buttons.find((b) => b.text === text);
  }
  if (!found) {
    throw new Error(`button not found: name='${name}' text='${text}' in [${snap.buttons.map((b) => `${b.name}:${b.text}`).join(", ")}]`);
  }
  return found;
}

function targetRect(snap, id) {
  const found = snap.board_targets.find((t) => t.id === id);
  if (!found) {
    throw new Error(`board target not found: ${id} in [${snap.board_targets.map((t) => t.id).join(", ")}]`);
  }
  return found;
}

function center(rect) {
  return { x: rect.x + rect.w / 2, y: rect.y + rect.h / 2 };
}

async function clickRect(rect, settleMs = 180) {
  const c = center(rect);
  await page.mouse.click(c.x, c.y);
  await page.waitForTimeout(settleMs);
}

async function clickButton(name, text = "") {
  const snap = await waitSnap(
    (s) => s.buttons.some((b) => (name && b.name === name) || (text && b.text === text)),
    `button ${name || text}`,
  );
  await clickRect(buttonRect(snap, { name, text }));
}

function buttonNames(snap) {
  return snap.buttons.map((b) => b.name || b.text);
}

function assertOnlyButtons(snap, allowed, context) {
  const names = buttonNames(snap);
  for (const n of names) {
    if (!allowed.includes(n)) {
      check(false, `${context}: unexpected active button ${n} in [${names.join(", ")}]`);
    }
  }
  for (const a of allowed) {
    if (!names.includes(a) && allowed.length === names.length) {
      check(false, `${context}: missing button ${a}`);
    }
  }
}

function housesByStatus(snap, status) {
  return snap.houses.filter((h) => h.status === status).map((h) => h.id).sort();
}

function assertPowerLabel(snap, expectedPower, context) {
  check(
    snap.power_text === `Power ${expectedPower}`,
    `${context}: HUD power '${snap.power_text}', expected 'Power ${expectedPower}'`,
  );
}

const MAIN_IDS = ["first_light", "house_backup", "microgrid"];
const DEEP_IDS = ["deep_panel", "deep_heater", "deep_house", "deep_microgrid"];
const EXPECTED_POWER = {
  first_light: "400 W",
  house_backup: "1.2 kW",
  microgrid: "3.6 kW",
  deep_panel: "400 W",
  deep_heater: "1.5 kW",
  deep_house: "1.2 kW",
  deep_microgrid: "3.6 kW",
};
const EXPECTED_HEADING = {
  first_light: "Lesson complete",
  house_backup: "Lesson complete",
  microgrid: "Microgrid online",
  deep_panel: "Deep dive complete",
  deep_heater: "Deep dive complete",
  deep_house: "Deep dive complete",
  deep_microgrid: "Deep dive complete",
};
const RAW_W_RE = /\b(?:1000|1200|1500|3600|9000)\s*W\b/;
const DATA_MEDIA = {
  microgrid: ["can", "ethernet", "rs485"],
  deep_microgrid: ["can", "ethernet", "rs485"],
};
const BREAKER_NAMES = ["BreakerOption_15", "BreakerOption_20", "BreakerOption_30"];

const levelsCompleted = [];
const unitsSeen = {};
const houseEvidence = {};
const dataEvidence = {};

function boardToScreen(cam, boardX, boardY) {
  return {
    x: boardX * cam.zoom + cam.offset_x + cam.board_origin_x,
    y: boardY * cam.zoom + cam.offset_y + cam.board_origin_y,
  };
}

async function testCamera(levelId, snap) {
  const cam0 = snap.camera;
  const beforeStep = snap.step_index;
  const emptyBoard = { x: 80, y: 520 };
  const p0 = boardToScreen(cam0, emptyBoard.x, emptyBoard.y);
  await page.mouse.move(p0.x, p0.y);
  await page.mouse.down();
  await page.mouse.move(p0.x + 60, p0.y - 50, { steps: 12 });
  await page.mouse.up();
  await page.waitForTimeout(200);
  let panned = await snapshot();
  const moved = Math.hypot(panned.camera.offset_x - cam0.offset_x, panned.camera.offset_y - cam0.offset_y);
  check(moved > 4, `camera pan did not move the view (${moved.toFixed(2)} px)`);
  check(panned.camera.recenter_visible === true, "Recenter chip should appear after a manual pan");
  check(panned.step_index === beforeStep, "panning the camera must not change the step");
  await capture(`${levelId}-camera-panned`, levelId);

  const zoomBefore = panned.camera.zoom;
  await page.mouse.move(360, 500);
  await page.mouse.wheel(0, 200);
  await page.waitForTimeout(200);
  const zoomed = await snapshot();
  check(zoomed.camera.zoom < zoomBefore - 0.01, `mouse wheel did not zoom out (${zoomBefore} -> ${zoomed.camera.zoom})`);
  check(zoomed.camera.recenter_visible === true, "Recenter chip should stay after manual zoom");
  await capture(`${levelId}-camera-zoomed`, levelId);

  const rc = zoomed.camera;
  await page.mouse.click(rc.recenter_x + rc.recenter_w / 2, rc.recenter_y + rc.recenter_h / 2);
  const recentered = await waitSnap(
    (s) =>
      s.level_id === levelId &&
      s.camera_settled &&
      s.camera.recenter_visible === false &&
      Math.hypot(s.camera.offset_x - s.camera.auto_offset_x, s.camera.offset_y - s.camera.auto_offset_y) < 1.5 &&
      Math.abs(s.camera.zoom - s.camera.auto_zoom) < 0.01,
    `${levelId} recenter`,
  );
  check(recentered.step_index === beforeStep, "recentering must not change the step");
  check(recentered.board_targets.length > 0, "recentering should keep the active targets visible");
  await capture(`${levelId}-camera-recentered`, levelId);
  return recentered;
}

async function playLevel(levelId, { dragFirst = false, wrongBreaker = false, initialCapture = false, cameraTest = false } = {}) {
  const intro = await waitSnap(
    (s) => s.screen === "intro" && s.level_id === levelId && s.buttons.some((b) => b.name === "StartWiringButton"),
    `${levelId} intro`,
  );
  assertOnlyButtons(intro, ["StartWiringButton"], `${levelId} intro`);
  await capture(`${levelId}-intro`, levelId);
  await clickButton("StartWiringButton");

  let snap = await waitSnap(
    (s) => s.screen === "workshop" && s.level_id === levelId && !s.animating && s.camera_settled && s.board_targets.length > 0,
    `${levelId} board ready`,
  );
  if (levelId === "deep_house") {
    check(intro.level_title === "Complete House Backup", `deep_house intro title '${intro.level_title}' should be Complete House Backup`);
    check(!JSON.stringify(intro).toLowerCase().includes("deep house"), "deep_house intro copy still contains Deep House");
  }
  if (initialCapture) {
    await capture(`${levelId}-start`, levelId);
  }
  if (snap.step_action === "breaker") {
    const ready = await waitSnap(
      (s) =>
        s.level_id === levelId &&
        s.step_action === "breaker" &&
        s.breaker_prompt.includes("Breaker rating") &&
        BREAKER_NAMES.every((name) => s.buttons.some((b) => b.name === name)),
      `${levelId} breaker rating ready at start`,
    );
    check(ready.breaker_prompt.includes("Breaker rating"), `${levelId} breaker prompt should be visible before tapping the breaker`);
    for (const name of BREAKER_NAMES) {
      const button = ready.buttons.find((b) => b.name === name);
      check(!!button && button.h >= 88 && button.w >= 88, `${levelId} ${name} should be at least 88x88 px: ${JSON.stringify(button)}`);
    }
    await capture(`${levelId}-breaker-ready`, levelId);
  }
  if (cameraTest) {
    snap = await testCamera(levelId, snap);
  }
  let didDrag = false;
  let wrongBreakerDone = false;
  let lastStep = -1;

  while (!snap.completed) {
    const before = snap.step_index;
    const action = snap.step_action;
    lastStep = before;

    if (levelId === "deep_microgrid") {
      if (before === 0) {
        check(
          JSON.stringify(housesByStatus(snap, "off")) === JSON.stringify(["h1", "h2", "h3"]),
          `deep_microgrid start houses should be off: ${JSON.stringify(snap.houses)}`,
        );
        await capture("deep_microgrid-houses-off", levelId);
      } else if (before === 1) {
        check(JSON.stringify(housesByStatus(snap, "connected")) === JSON.stringify(["h1"]), `deep_microgrid h1 should be connected: ${JSON.stringify(snap.houses)}`);
        check(JSON.stringify(housesByStatus(snap, "off")) === JSON.stringify(["h2", "h3"]), "deep_microgrid h2,h3 should be off");
        await capture("deep_microgrid-h1-connected", levelId);
      } else if (before === 2) {
        check(JSON.stringify(housesByStatus(snap, "connected")) === JSON.stringify(["h1", "h2"]), "deep_microgrid h1,h2 should be connected");
        await capture("deep_microgrid-h2-connected", levelId);
      }
    }
    if (levelId === "microgrid" && before === 0) {
      check(JSON.stringify(housesByStatus(snap, "off")) === JSON.stringify(["h1", "h2", "h3", "h4", "h5", "h6", "h7", "h8", "h9"]), "microgrid houses should all start off");
      await capture("microgrid-houses-off", levelId);
      // Clicking a non-active house must do nothing (relevance gating).
      const h2 = snap.houses.find((h) => h.id === "h2");
      if (h2) {
        const beforeSnap = snap;
        await clickRect(h2, 300);
        const afterSnap = await snapshot();
        check(afterSnap.step_index === beforeSnap.step_index, "clicking a non-active house advanced the step");
        check(afterSnap.instruction === beforeSnap.instruction, "clicking a non-active house changed the instruction");
        check((afterSnap.last_error?.code || "") === "", `clicking a non-active house raised error ${afterSnap.last_error?.code}`);
        await capture("microgrid-off-target-ignored", levelId);
      }
    }

    if (action === "route") {
      const src = targetRect(snap, snap.step_source);
      const dst = targetRect(snap, snap.step_target);
      const sc = center(src);
      const dc = center(dst);
      if (dragFirst && !didDrag) {
        didDrag = true;
        await page.mouse.move(sc.x, sc.y);
        await page.mouse.down();
        await page.mouse.move(dc.x, dc.y, { steps: 18 });
        await page.mouse.up();
        snap = await waitSnap((s) => s.level_id === levelId && s.step_index > before, `${levelId} drag route`);
        await capture(`${levelId}-cable-dragged`, levelId);
      } else {
        await clickRect(src);
        await page.waitForTimeout(120);
        await clickRect(dst);
        snap = await waitSnap((s) => s.level_id === levelId && s.step_index > before, `${levelId} tap-tap route`);
        await capture(`${levelId}-cable-routed`, levelId);
      }
    } else if (action === "connect") {
      await clickRect(targetRect(snap, snap.step_connector));
      snap = await waitSnap((s) => s.level_id === levelId && s.step_index > before, `${levelId} connect`);
      const isFirstAnimation = levelId === "first_light" && before === 1;
      if (!isFirstAnimation) {
        await page.keyboard.press("Enter");
      }
      snap = await waitSnap((s) => s.level_id === levelId && !s.animating, `${levelId} seating finished`, 20000);
      await capture(`${levelId}-connector-seated`, levelId);
    } else if (action === "connect_group") {
      const first = snap.board_targets[0];
      await clickRect(first);
      await page.keyboard.press("Enter");
      snap = await waitSnap((s) => s.level_id === levelId && s.step_index > before && !s.animating, `${levelId} group connect`, 25000);
      await capture(`${levelId}-group-seated`, levelId);
    } else if (action === "switch") {
      await clickRect(targetRect(snap, snap.step_switch));
      snap = await waitSnap((s) => s.level_id === levelId && s.step_index > before, `${levelId} switch ${snap.step_switch}`);
      await capture(`${levelId}-${snap.step_switch}-switched`, levelId);
    } else if (action === "breaker") {
      const breaker = targetRect(snap, snap.step_breaker);
      await clickRect(breaker);
      let afterTap = await waitSnap(
        (s) => s.level_id === levelId && s.buttons.some((b) => b.name.startsWith("BreakerOption_")),
        `${levelId} breaker options`,
      );
      assertOnlyButtons(
        afterTap,
        ["BreakerOption_15", "BreakerOption_20", "BreakerOption_30", "WhyButton", "BottomGlossaryButton", "BottomSettingsButton", "BottomRestartButton", "BottomTitleButton", "ContinueButton"],
        `${levelId} breaker step buttons`,
      );
      check(afterTap.breaker_prompt.includes("Breaker rating"), `${levelId} breaker prompt should stay visible after tapping the breaker`);
      for (const name of BREAKER_NAMES) {
        const button = afterTap.buttons.find((b) => b.name === name);
        check(!!button && button.h >= 88 && button.w >= 88, `${levelId} ${name} after breaker tap should be at least 88x88 px: ${JSON.stringify(button)}`);
      }
      await capture(`${levelId}-breaker-options`, levelId);
      if (wrongBreaker && !wrongBreakerDone) {
        wrongBreakerDone = true;
        await clickRect(buttonRect(afterTap, { name: "BreakerOption_15" }));
        const rejected = await waitSnap(
          (s) => s.level_id === levelId && s.step_index === before && s.last_error?.code === "breaker_undersized",
          `${levelId} undersized breaker rejection`,
        );
        check(!rejected.buttons.some((b) => b.name.startsWith("BreakerOption_")), "breaker options should hide after an undersized choice");
        check(rejected.breaker_prompt === "", "breaker rating prompt should hide with the options after an undersized choice");
        await capture(`${levelId}-breaker-rejected`, levelId);
        await clickRect(breaker);
        afterTap = await waitSnap(
          (s) => s.level_id === levelId && s.breaker_prompt.includes("Breaker rating") && s.buttons.some((b) => b.name.startsWith("BreakerOption_")),
          `${levelId} breaker options reopened`,
        );
      }
      await clickRect(buttonRect(afterTap, { name: "BreakerOption_20" }));
      snap = await waitSnap((s) => s.level_id === levelId && s.step_index > before, `${levelId} breaker chosen`);
      await capture(`${levelId}-breaker-chosen`, levelId);
    } else {
      throw new Error(`${levelId}: unknown step action ${action}`);
    }

    snap = await waitSnap(
      (s) =>
        s.level_id === levelId &&
        !s.animating &&
        s.camera_settled &&
        (s.completed || (s.step_index > before && s.board_targets.length > 0)),
      `${levelId} step ${before + 1} ready`,
    );
  }

  // Completion, snow thaw, visible Continue, SI power and house lights.
  const done = await waitSnap(
    (s) => s.level_id === levelId && s.completed && s.all_thawed && s.continue_visible && s.camera_settled,
    `${levelId} thaw + Continue`,
    65000,
  );
  const expectedPower = EXPECTED_POWER[levelId];
  assertPowerLabel(done, expectedPower, `${levelId} HUD`);
  unitsSeen[levelId] = done.power_text;
  check(!RAW_W_RE.test(done.power_text), `${levelId} HUD power uses raw watts: ${done.power_text}`);
  if (levelId === "microgrid") {
    check(housesByStatus(done, "powered").length === 9, `microgrid completion should light all 9 houses: ${JSON.stringify(done.houses)}`);
    houseEvidence.microgrid = done.houses;
  }
  if (levelId === "deep_microgrid") {
    check(JSON.stringify(housesByStatus(done, "powered")) === JSON.stringify(["h1", "h2", "h3"]), "deep_microgrid completion should light all 3 houses");
    houseEvidence.deep_microgrid = done.houses;
  }
  if (levelId === "deep_house") {
    check(done.done_text.toLowerCase().includes("house backup complete"), `deep_house done text should say House backup complete: '${done.done_text}'`);
    check(!JSON.stringify(done).toLowerCase().includes("deep house"), "deep_house completion copy still contains Deep House");
  }
  if (DATA_MEDIA[levelId]) {
    const links = Array.isArray(done.data_links) ? done.data_links : [];
    const media = [...new Set(links.map((link) => link.media))].sort();
    check(links.length === 4, `${levelId} should have 4 data links, got ${links.length}`);
    check(JSON.stringify(media) === JSON.stringify(DATA_MEDIA[levelId]), `${levelId} data media should be ${JSON.stringify(DATA_MEDIA[levelId])}, got ${JSON.stringify(media)}`);
    check(done.data_layer_complete === true, `${levelId} data layer should be complete`);
    check(done.telemetry_text.includes("3.6 kW") && done.telemetry_text.includes("50 A") && done.telemetry_text.includes("60.0 Hz"), `${levelId} telemetry missing powers/capacity/frequency: '${done.telemetry_text}'`);
    check(!RAW_W_RE.test(done.telemetry_text), `${levelId} telemetry uses raw watts: '${done.telemetry_text}'`);
    dataEvidence[levelId] = { links: links.length, media, telemetry: done.telemetry_text };
    await capture(`${levelId}-data-monitor`, levelId);
  }
  await capture(`${levelId}-complete-lit`, levelId);

  await clickButton("ContinueButton");
  const results = await waitSnap(
    (s) => s.screen === "modal" && s.level_id === levelId && s.modal_heading === EXPECTED_HEADING[levelId],
    `${levelId} results modal`,
  );
  const powerLine = results.modal_lines.find((line) => line.startsWith("Power ")) || "";
  check(powerLine.includes(`Power ${expectedPower}`), `${levelId} results power line '${powerLine}' should contain 'Power ${expectedPower}'`);
  check(!RAW_W_RE.test(powerLine), `${levelId} results line uses raw watts: ${powerLine}`);
  if (DATA_MEDIA[levelId]) {
    const dataLine = results.modal_lines.find((line) => line.startsWith("Data: ")) || "";
    check(dataLine.includes("3.6 kW") && dataLine.includes("50 A"), `${levelId} results data line '${dataLine}' should report power and capacity limit`);
    check(!RAW_W_RE.test(dataLine), `${levelId} results data line uses raw watts: ${dataLine}`);
  }
  if (levelId === "deep_house") {
    check(results.modal_lines.some((line) => line.includes("Complete House Backup")), "results modal should use Complete House Backup wording");
    check(!results.modal_lines.some((line) => line.toLowerCase().includes("deep house")), "results modal still says Deep House");
  }
  if (levelId === "first_light") {
    check(!results.modal_lines.some((line) => line.includes("1500 W")), "results contains 1500 W");
  }
  await capture(`${levelId}-results`, levelId);
  levelsCompleted.push(levelId);
  check(lastStep >= 0, `${levelId} had no steps`);
  return results;
}

try {
  await page.goto(`http://127.0.0.1:${port}/index.html?e2e=1`, { waitUntil: "load" });
  await page.waitForFunction(
    () => {
      const canvas = document.querySelector("canvas");
      return !!canvas && canvas.width > 0 && canvas.height > 0;
    },
    null,
    { timeout: 60000 },
  );
  const title = await waitSnap((s) => s.screen === "title" && s.buttons.some((b) => b.name === "StartButton"), "title screen", 60000);
  assertOnlyButtons(title, ["StartButton", "DeepButton", "SettingsButton", "AboutButton"], "title screen");
  check(title.audio?.music_tracks === 3, `title audio should load 3 music tracks: ${JSON.stringify(title.audio)}`);
  check(title.audio?.sfx_cues === 7, `title audio should load 7 SFX cues: ${JSON.stringify(title.audio)}`);
  check(title.audio?.music_playing === true, `title music should be playing: ${JSON.stringify(title.audio)}`);
  check(title.audio?.music_muted === false, `title music should not be muted: ${JSON.stringify(title.audio)}`);
  await capture("title");
  await clickButton("AboutButton");
  const about = await waitSnap((s) => s.screen === "modal" && s.modal_heading === "About & Legal", "About & Legal modal");
  const aboutText = about.modal_lines.join(" ");
  check(about.modal_lines.some((line) => line.includes("Version 0.4.0")), `About & Legal version line should show Version 0.4.0: ${JSON.stringify(about.modal_lines)}`);
  check(/no pre-made assets are used/i.test(aboutText), "About & Legal should state that no pre-made assets are used");
  check(/music and sound effects/i.test(aboutText), "About & Legal should disclose AI-generated music and sound effects");
  check(!/pre-made assets and AI use/i.test(aboutText), "About & Legal still implies pre-made assets were used");
  await capture("about-legal");
  await clickButton("CloseButton");
  await waitSnap((s) => s.screen === "title", "title after About & Legal");

  // Sound toggle: off mutes/pauses music and suppresses cues, on resumes.
  await clickButton("SettingsButton");
  const settingsOn = await waitSnap((s) => s.screen === "modal" && s.modal_heading === "Settings" && s.audio?.sound_enabled === true, "Settings modal");
  check(settingsOn.audio.music_playing === true, `Settings music should play when sound is on: ${JSON.stringify(settingsOn.audio)}`);
  await clickButton("sound");
  const soundOff = await waitSnap((s) => s.screen === "modal" && s.modal_heading === "Settings" && s.audio?.sound_enabled === false, "Sound off");
  check(soundOff.audio.music_muted === true && soundOff.audio.sfx_muted === true, `Sound off should mute music and SFX buses: ${JSON.stringify(soundOff.audio)}`);
  check(soundOff.audio.music_playing === false, `Sound off should pause music: ${JSON.stringify(soundOff.audio)}`);
  const countWhileOff = soundOff.audio.cue_play_count;
  await clickButton("reduced_motion");
  await page.waitForTimeout(250);
  const mutedToggle = await snapshot();
  check(mutedToggle?.audio?.sound_enabled === false, "Reduced motion toggle should keep sound off");
  check(mutedToggle?.audio?.cue_play_count === countWhileOff, `Muted toggle should not play a cue: ${JSON.stringify(mutedToggle?.audio)}`);
  await clickButton("reduced_motion");
  await page.waitForTimeout(180);
  await clickButton("sound");
  const soundOn = await waitSnap((s) => s.screen === "modal" && s.modal_heading === "Settings" && s.audio?.sound_enabled === true && s.audio?.music_muted === false, "Sound on");
  check(soundOn.audio.music_playing === true, `Sound on should resume music: ${JSON.stringify(soundOn.audio)}`);
  check(soundOn.audio.cue_play_count > countWhileOff, `Sound on should resume cue playback: ${JSON.stringify(soundOn.audio)}`);
  const soundToggleOff = mutedToggle?.buttons?.find((b) => b.name === "reduced_motion");
  check(!!soundToggleOff, "Settings toggle row should remain visible for E2E");
  await clickButton("CloseButton");
  await waitSnap((s) => s.screen === "title" && s.buttons.some((b) => b.name === "StartButton"), "title after Settings audio check");
  await clickButton("StartButton");
  await waitSnap((s) => s.screen === "intro" && s.level_id === "first_light", "First Light intro");

  // Main path: First Light -> House Backup -> Microgrid.
  let first = true;
  for (let i = 0; i < MAIN_IDS.length; i += 1) {
    const levelId = MAIN_IDS[i];
    if (!first) {
      const intro = await waitSnap((s) => s.screen === "intro" && s.level_id === levelId, `${levelId} intro`);
      check(intro.level_id === levelId, `expected intro for ${levelId}`);
    }
    first = false;
    await playLevel(levelId, {
      dragFirst: levelId === "first_light",
      cameraTest: levelId === "first_light",
      wrongBreaker: false,
      initialCapture: levelId === "microgrid",
    });
    if (i < MAIN_IDS.length - 1) {
      await clickButton("NextButton");
    }
  }
  // From the final main results back to title, then open Deep Wiring.
  await clickButton("TitleButton");
  await waitSnap((s) => s.screen === "title", "title after main path");
  await clickButton("DeepButton");
  const deepMenu = await waitSnap((s) => s.screen === "modal" && s.modal_heading === "Deep Wiring", "deep menu");
  for (const id of DEEP_IDS) {
    check(buttonNames(deepMenu).includes(`Deep_${id}`), `deep menu missing ${id}`);
  }
  const completeHouseButton = deepMenu.buttons.find((b) => b.name === "Deep_deep_house");
  check(completeHouseButton?.text === "Complete House Backup", `deep menu deep_house label '${completeHouseButton?.text}' should be Complete House Backup`);
  check(!JSON.stringify(deepMenu).toLowerCase().includes("deep house"), "deep menu still says Deep House");
  await capture("deep-wiring-menu");

  for (let i = 0; i < DEEP_IDS.length; i += 1) {
    const levelId = DEEP_IDS[i];
    if (i > 0) {
      const menu = await waitSnap((s) => s.screen === "modal" && s.modal_heading === "Deep Wiring", "deep menu again");
      check(buttonNames(menu).includes(`Deep_${levelId}`), `deep menu missing ${levelId}`);
    }
    await clickButton(`Deep_${levelId}`);
    await playLevel(levelId, {
      wrongBreaker: levelId === "deep_heater",
      initialCapture: levelId === "deep_microgrid",
    });
    if (i < DEEP_IDS.length - 1) {
      await clickButton("DeepAgainButton");
    }
  }
  await clickButton("TitleButton");
  const finalTitle = await waitSnap((s) => s.screen === "title", "title after deep levels");
  audioFinal = finalTitle.audio || null;
  const expectedCues = ["ui_open", "ui_toggle", "ui_start", "ui_pick", "ui_ok", "ui_error", "ui_complete"];
  for (const cue of expectedCues) {
    check(audioFinal?.played_cues?.includes(cue), `full playthrough should exercise cue ${cue}: ${JSON.stringify(audioFinal)}`);
  }
} catch (error) {
  failures.push(String(error));
  console.error(error);
  try {
    await capture("failure-state");
  } catch {
    // ignore screenshot failure
  }
}

const canvas = await page.evaluate(() => {
  const c = document.querySelector("canvas");
  return c ? { width: c.width, height: c.height } : null;
});

await browser.close();
server.close();

const hashes = new Set(steps.map((s) => s.sha256));
const distinctScreens = hashes.size;
const loaded = logs.some((text) => text.includes("Glossary loaded")) || logs.some((text) => text.includes("Godot Engine"));
const badLogs = logs.filter((text) => /SCRIPT ERROR|Failed to load|ERROR:/.test(text));
const badErrors = errors.filter((text) => !/favicon/i.test(text));

check(loaded, "Godot/Glossary log not seen");
check(canvas?.width === 720 && canvas?.height === 1280, `canvas size ${JSON.stringify(canvas)}`);
check(badLogs.length === 0, `console errors: ${JSON.stringify(badLogs)}`);
check(badErrors.length === 0, `page errors: ${JSON.stringify(badErrors)}`);
check(distinctScreens >= 25, `only ${distinctScreens} distinct screens`);
check(JSON.stringify(levelsCompleted) === JSON.stringify([...MAIN_IDS, ...DEEP_IDS]), `levels completed out of order/incomplete: ${JSON.stringify(levelsCompleted)}`);
check(unitsSeen.microgrid === "Power 3.6 kW", "microgrid HUD should show 3.6 kW");
check(unitsSeen.deep_microgrid === "Power 3.6 kW", "deep microgrid HUD should show 3.6 kW");
check(!!houseEvidence.microgrid && houseEvidence.microgrid.every((h) => h.status === "powered"), "microgrid house evidence missing");
check(!!houseEvidence.deep_microgrid && houseEvidence.deep_microgrid.every((h) => h.status === "powered"), "deep_microgrid house evidence missing");

const ok = failures.length === 0;
const summary = {
  ok,
  canvas,
  distinctScreens,
  levelsCompleted,
  mainPathCompleted: MAIN_IDS.every((id) => levelsCompleted.includes(id)),
  deepCompleted: DEEP_IDS.every((id) => levelsCompleted.includes(id)),
  unitsSeen,
  houseEvidence,
  dataEvidence,
  audioEvidence: audioFinal,
  checks,
  failures,
  steps: steps.map((s) => ({ step: s.step, name: s.name, level: s.level, screenshot: s.screenshot })),
  badLogs,
  badErrors,
};
await writeFile(join(outDir, "browser-e2e-summary.json"), JSON.stringify(summary, null, 2) + "\n");
console.log(JSON.stringify({ ...summary, steps: summary.steps.length }, null, 2));
if (!ok) {
  process.exit(1);
}
