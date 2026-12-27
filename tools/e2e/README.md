# Browser interaction E2E

`run_browser_e2e.mjs` is the browser-level runtime check in CI/CD E2E testing. It
plays the exported browser build from the title screen through all seven levels
with real mouse clicks and one cable drag on the canvas, waits for the game to
respond, captures a screenshot after every action to `artifacts/browser-e2e/`,
and writes `browser-e2e-summary.json`.

It verifies functional runtime behavior only: console/page errors, canvas size,
level completion order, SI power text, house states, breaker prompt and 88 px
rating buttons, Complete House Backup wording, data links/media/telemetry,
control visibility and relevance gating, camera behavior and snow thaw. It is
**not** a VLA evaluation; VLA evaluation is a separate action for WHY and WHAT
comprehension, instruction and conceptual gaps (see `../vla/README.md`).

## Run

```sh
~/.local/bin/godot-std --headless --path game --export-release "Web" "$PWD/build/web/index.html"
node tools/e2e/run_browser_e2e.mjs build/web artifacts/browser-e2e
```

CI installs the standard Godot 4.8 build as `godot` and runs this script in the
`web-export` job after the browser smoke check.

## What it plays

1. **Title -> First Light**: intro, camera check (background pan, mouse-wheel
   zoom and Recenter restore the auto-frame), drag the PV cable panel to wall,
   seat PV+ and PV-, thaw, Continue, result.
2. **House Backup**: three series links, inverter, battery, AC heater, splices,
   thaw and result.
3. **Microgrid**: house feeder, three 5-port connectors, tie feeder, tie group,
   four data links (controller/inverter Ethernet, inverter/battery CAN,
   inverter/PCC RS-485, controller/House 1 relay Ethernet), PCC, replication;
   all nine houses must report `powered` and show lit windows; results must show
   `Power 3.6 kW` and a `Data:` telemetry line with all three media.
4. **Deep Wiring menu**: Deep Solar Panel, Deep Heater Load (breaker prompt and
   three 88 px buttons visible immediately; wrong 15 A choice rejected before
   20 A is chosen), Complete House Backup (label/intro/done/results checked
   against `Deep House`), and Deep Microgrid (houses go
   `off -> connected -> powered`; four data links; PCC opened, transfer switch
   closed; islanded telemetry). Every level thaws snow and shows its result.

## Read-only browser E2E feed

The page URL must contain `e2e=1` (the runner opens `index.html?e2e=1`). On Web
only, `Main.gd` publishes `window.__coldStartE2E` when the snapshot changes:
screen, level id, step index/action/cable/instruction, HUD power and melt text,
visible button rectangles, breaker prompt/options, active board-target
rectangles in 720 x 1280 screen coordinates (already transformed by the board
camera), house states/rects, data link count/media list, `data_layer_complete`,
`telemetry_text`, `audio` (`music_tracks`, `sfx_cues`, `music_track`,
`music_playing`, `music_muted`, `sfx_muted`, `last_cue`, `cue_play_count`,
`played_cues`), last error, `camera_settled` and camera
offset/zoom/Recenter state. It only reports state; it never injects input and
has no effect on normal play. Playwright clicks and drags at the reported
coordinates.

## Outputs

- `artifacts/browser-e2e/01-title.png` ... action screenshots (including
  `*-houses-off.png`, `*-connected.png`, `*-complete-lit.png` and
  `*-breaker-options.png` / `*-breaker-rejected.png` evidence)
- `artifacts/browser-e2e/browser-e2e-summary.json`: completion list, units seen,
  house evidence, data evidence, audio evidence, checks, failures, screenshot
  list, log/page errors. The v0.4.0 run records 98 action steps/screens and
  also opens the About & Legal and Settings modals (no extra screenshot) to
  check Version 0.4.0, AI-audio/no-pre-made disclosure, 3 music tracks, 7 cues,
  music playback, Sound off/on mute/pause/resume and cue suppression, then
  asserts all seven cue names were exercised during the playthrough.

## Separate VLA evaluation

The screenshots and summary can feed a separate VLA evaluation action (manual or
model-driven) for WHY/WHAT gaps; see `../vla/README.md`,
`../vla/WHY_WHAT_PROMPT.md` and `../vla/REAL_WORLD_PROMPT.md`.
