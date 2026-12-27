# Scripted VLA interaction run

`run_vla.mjs` plays the exported browser build from the title screen through
all seven levels with real mouse clicks and one cable drag on the canvas. It
waits for the game to respond, captures a screenshot after every action to
`artifacts/vla/`, and writes `vla-summary.json`.

It is the browser-level interaction rung of the testing ladder (unit tests ->
headless E2E -> scripted VLA interaction -> human playtest). The screenshots are
reviewed visually; the script fails on console/page errors, wrong canvas size,
missing levels, wrong power text, raw `W` values of 1000 or more, wrong house
states, hidden/unrelated active controls, or fewer than 25 distinct screens.

## Run

```sh
~/.local/bin/godot-std --headless --path game --export-release "Web" "$PWD/build/web/index.html"
node tools/vla/run_vla.mjs build/web artifacts/vla
```

(CI installs the standard Godot 4.8 build as `godot` and runs the same script in
the `web-export` job after the browser smoke check.)

## What it plays

1. **Title -> First Light**: intro, camera check (background pan, mouse-wheel
   zoom and Recenter restore the auto-frame), drag the PV cable panel to wall,
   seat PV+ and PV-, thaw, Continue, result.
2. **House Backup**: three series links, inverter, battery, AC heater, splices,
   thaw and result.
3. **Microgrid**: house feeder, three 5-port connectors, tie feeder, tie group,
   PCC, replication; all nine houses must report `powered` and show lit
   windows; HUD/results must show `Power 3.6 kW`.
4. **Deep Wiring menu**: Deep Solar Panel, Deep Heater Load (with a wrong 15 A
   breaker choice rejected before 20 A is chosen), Deep House, and Deep
   Microgrid (houses go `off -> connected -> powered`; PCC opened, transfer
   switch closed). Every level thaws snow and shows its result.

## Read-only VLA feed

The page URL must contain `vla=1` (the runner opens `index.html?vla=1`). On Web
only, `Main.gd` publishes `window.__coldStartVla` when the snapshot changes:
screen, level id, step index/action/instruction, HUD power and melt text,
visible button rectangles, active board-target rectangles in 720 x 1280 screen
coordinates (already transformed by the board camera), house states/rects, last
error, `camera_settled` and camera offset/zoom/Recenter state. It only reports state; it never injects input and
has no effect on normal play. Playwright clicks and drags at the reported
coordinates.

## Outputs

- `artifacts/vla/01-title.png` ... action screenshots (including
  `*-houses-off.png`, `*-connected.png`, `*-complete-lit.png` and
  `*-breaker-options.png` / `*-breaker-rejected.png` evidence)
- `artifacts/vla/vla-summary.json`: completion list, units seen, house
  evidence, checks, failures, screenshot list, log/page errors.

## Real-world reflection

After a passing run, the exact question to ask the VLA agent is in
`REAL_WORLD_PROMPT.md`; the recorded answer for the v0.2.0 playthrough is in
`docs/VLA_EMULATION_ASSESSMENT.md`.
