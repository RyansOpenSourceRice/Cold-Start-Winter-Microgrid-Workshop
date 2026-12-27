# Playtest feedback: lit houses, SI units, relevance gating + camera, full-game VLA

## Goal

Close the first-playthrough observations without expanding the jam scope:

1. Houses read as clearly **off / connected / powered**, with warm yellow interior/window light only when power is active.
2. A VLA run plays the **whole game** (main path + all four deep levels) in the exported browser build, then the agent is asked whether it could emulate the playthrough in the real world and, if not, what would be needed to gain the skill.
3. Power is shown with SI prefixes (`400 W`, `1.2 kW`, `1.5 kW`, `3.6 kW`), never raw `1500 W`, `3600 W` or `1000 W`.
4. Only step-relevant things are interactive/visible; the board camera frames the active target and can pan/zoom for larger boards; level data and UI are constructed only when needed.
5. Everything is covered by unit tests, headless E2E, the full-game browser VLA, visual screenshot review, pre-commit and OpenGrep.

Assumption: "VLA agent" means the repo's scripted browser VLA runner (Playwright + screenshots + real canvas clicks), not a hosted external model. No API keys are added. The real-world answer is produced by the implementing AI agent after reviewing the playthrough screenshots, and the exact question is checked in for reproducibility.

## Current state (why the observations happen)

- `game/scripts/board_view.gd:815` draws houses with `powered = state.completed`; only two tiny window rectangles change colour (`:829`). The body stays dark, there is no glow/interior light or state text, and in `deep_microgrid` each house breaker (`levels.gd:787`) has no visible effect on its house.
- `game/scripts/workshop.gd:678` formats HUD power with `"Power %d W" % int(state.power_w)`; `Main.gd:299` does the same in results; `levels.gd` hardcodes `1500 W` in labels and sentences (`:59, :247, :609, :611, :616, :689`) and `3600` is the microgrid/deep microgrid `power_w`.
- `game/scripts/board_view.gd` draws a fixed 720 x 760 board with one transform-free coordinate space; every node is hit-tested on every tap (`_node_at`, `:180`), and `_draw_nodes` (`:491`) draws all nodes regardless of visibility.
- `Main.gd` calls `Levels.all_levels()` / `main_levels()` / `deep_levels()`, and those build every level dictionary even when only one is launched (`levels.gd:132`).
- `tools/vla/run_vla.mjs` only covers First Light with hardcoded coordinates (9 steps). It cannot play the rest of the game or survive camera motion.

## Design decisions

### A. Units: one pure formatter, no raw three-zero watt values

- New engine-free `game/core/units.gd`:
  - `Units.format_power(watts: float) -> String` and a generic `format_si(value, unit, ...)` using prefixes `W/kW/MW` (and `V/mV`, `A/mA` only if needed).
  - Prefix chosen so the rounded mantissa stays in `[1, 1000)`; at most 2 decimals, trailing zeros and trailing dot trimmed; no thousands separators; `0` stays `0 W`; rounding that would produce `1000 W` carries to `1 kW`.
  - Examples: `0 W`, `12 W`, `400 W`, `999 W`, `1 kW` (1000), `1.2 kW` (1200), `1.5 kW` (1500), `3.6 kW` (3600), `9 kW` (9000), `12 kW` (12000), `1 MW` (1000000).
- Use it in HUD (`workshop.gd`), results (`Main.gd`), level labels/intros/done text (`levels.gd`), and user-visible `name` strings in `game/core/data/electrical.json` (`Electric heater 120 V 1.5 kW`, etc.). Keep numeric `watts` fields and internal ids (`heater_1500w`) unchanged so rules and tests stay stable.
- Do not rewrite internal test failure messages unless they are player-facing; add a copy guard test that recursively scans every level string, glossary entry and modal copy for `\b(?:1000|1500|3600|1200)\s*W\b` and fails.

### B. House power state and obvious lighting

- Add a deterministic core predicate in `game/core/workshop_state.gd`:
  - `house_status(node_id) -> String` returning `"off"`, `"connected"` or `"powered"` for `subtype == "house"` nodes, `""` otherwise.
  - `"powered"` when `completed` is true (all levels with houses).
  - `"connected"` in `deep_microgrid` when that house's breaker is closed but the microgrid bus is not yet live: give each house node a `house_breaker` field (`h1 -> br_h1`, `h2 -> br_h2`, `h3 -> br_h3`); the breaker closes on steps 1-3, bus becomes live only after the transfer switch (completion).
  - Everything else is `"off"`. `microgrid` replicas (`h4..h9`) stay `"off"` until completion, then `"powered"`.
- Rendering in `board_view.gd` (`subtype == "house"`):
  - **off**: cool slate facade, dark blue windows, no glow, pill badge `NO POWER` (slate/ice).
  - **connected**: same dark windows, small amber pilot dot + badge `CONNECTED` (words + dot, never colour alone).
  - **powered**: warm amber interior wall fill, bright lamp-yellow (`#f7c948`) windows with a lighter inner highlight and mullion cross, lit door transom/side light, soft translucent lamp halo around windows (drawn before roof/snow so snow cap remains on top), badge `POWER ON` with a small lamp/bolt glyph. Keep the existing roof/chimney/snow cap and add snow only after lights so lit windows remain visible.
  - Enlarge house nodes enough for readable badges: about 110 x 100 in `deep_microgrid` and `microgrid`; shift the rows below (breakers/connectors/snow/replicas) or raise the logical board height, then let the camera frame it. No overlaps with neighbours, snow zones or active hit rects.
- Keep colourblind/contrast rules: state text + glyph, no red; snow melt remains visible; reduced motion has no flicker (houses are static state, optional halo is steady).

### C. Relevance gating, camera and lazy construction

- **Actionable nodes**: `WorkshopState.actionable_nodes() -> Array` = highlighted nodes for the current step (`route` returns source + target, `connect` connector, `connect_group` group, `switch` switch, `breaker` breaker, `completed` empty). `BoardView.set_active_nodes(ids)`:
  - Only active nodes receive press/release/click events; taps on other nodes are ignored (no error text, no state change); drag may only start on the active route source and end on the active target.
  - Dim non-active nodes/wires to about 0.35 alpha so the active target reads first; completed board disables all board input.
  - `Workshop` sets board input disabled during intro, pause, seating animation, results and when `_finished`; after `_refresh_step_ui` push the new active set.
  - Hide/disable step-irrelevant controls: `Why?` hidden when the current term has no glossary entry; breaker option row only on breaker steps (already); Continue only when thawed (already); bottom-bar Pause only while started and not finished; no inactive control accepts input. Keep Glossary/Settings/Restart/Title available where they apply.
- **Camera**: new engine-free `game/core/view_frame.gd`:
  - Pure helper `fit(view_size, content_bounds, target_bounds, min_zoom, max_zoom) -> Dictionary` with `offset`, `zoom`, `visible_rect`; `clamp_offset`.
  - Viewport stays the 720 x 760 board area. Optional `board_size` on a level (default 720 x 760) allows larger deep layouts.
  - Default zoom fits full content when it fits; when a step has active targets, frame the union of active node rects plus margin, clamped to content bounds; zoom range `[0.75, 1.15]` so text stays legible. Completion frames all content (all houses/snow visible).
  - `BoardView` applies transform while drawing (fill background first, then `draw_set_transform`), converts pointer coordinates view ↔ board, enforces 88 px minimum hit targets in **screen** space (`88 / zoom` in board space), and culls nodes/wires/hints/snow outside `visible_rect` grown by a margin.
  - Manual pan by dragging empty board background; mouse wheel zoom on desktop; auto-frame resumes when the step changes or a small `Recenter` chip (shown only when panned away) is tapped. Smooth tween for camera moves, instant when `Settings.reduced_motion` is on. No camera panning is required to finish a level.
  - Completion/overlay screens must not let background drags move the board.
- **Lazy construction**:
  - `Levels.by_id(id)` dispatches directly to the requested level function instead of calling `all_levels()`; add lightweight metadata lists (`ids(difficulty)`, `meta(id)` with title/phase/subtitle) so title/Deep Wiring/results screens build without constructing every level dictionary.
  - `Main.gd` uses metadata for menus/results titles; constructs a level dictionary only when launching it; `_run_e2e_smoke` iterates ids and loads one level at a time.
  - Keep existing lazy workshop creation (`_ensure_workshop`) and modal/glossary-on-open; clear per-level transient state/animation on `start_level`. Board culling above is the draw-time dynamic load; do not split scripts/remote assets (Godot Web packs all scripts into the PCK).

### D. Full-game VLA and real-world assessment

- Add a read-only browser test feed, enabled only when the page URL contains `vla=1` (guarded with `OS.has_feature("web")` + `JavaScriptBridge`; no effect on normal play; no secrets):
  - New `game/autoload/VlaBridge.gd` (registered in project.godot, via Godot MCP or project settings) publishes `window.__coldStartVla` JSON only when the snapshot changes. Snapshot: `screen` (`title`/`intro`/`workshop`/`results`/`modal`/`paused`), `level_id`, `step_index`, `instruction`, `power_text`, `melt_text`, `completed`, `continue_visible`, visible button targets `{name, text, x, y, w, h}` (title, bottom bar, intro, breaker choices, Continue, modal/deep/results buttons), `board_targets` `{id, x, y, w, h}` in 720 x 1280 screen coordinates (already through the camera), `houses` `{id, status, x, y, w, h}`, and last error text.
  - It only **reports** state; it never accepts or injects input. Playwright still sends real mouse events to canvas coordinates.
- Rewrite `tools/vla/run_vla.mjs` as a whole-game player:
  - Viewport 720 x 1280; wait for canvas; click buttons by their reported visible rects (title Start, intro Start wiring, results Next/More Deep Wiring/Back to title, Deep menu entries); for board steps use `board_targets`: tap-tap for `route` on most levels and one real press-move-release drag to exercise the drag path; tap active connector/switch; on breaker steps tap the breaker then the reported rating button; press Enter to skip seating animation after the first unskipped animation; poll `continue_visible` while snow melts (generous timeout) then Continue.
  - Plays **First Light → House Backup → Microgrid → result → Deep Wiring → Deep Solar Panel → Deep Heater Load → Deep House → Deep Microgrid**, asserting each results screen and recording a screenshot after every action under `artifacts/vla/NN-<level>-<step>.png`.
  - Assertions in `vla-summary.json`: all 7 level ids completed; main path completed in order; all deep ids completed; no script errors/failed loads/page errors; at least one distinct screenshot per action with `distinctScreens` check; power text/results text use SI (expect `400 W`, `1.2 kW`, `1.5 kW`, `3.6 kW`, and regex rejection of `(1000|1200|1500|3600)\s*W`); off-target click leaves state unchanged; in `deep_microgrid` house statuses go `off → connected` after each breaker and `powered` after completion; `microgrid` houses are `powered` at completion; capture dedicated screenshots of house off/connected/powered states.
  - Keep CI command `node tools/vla/run_vla.mjs build/web artifacts/vla` and the `cold-start-vla` artifact; update `tools/vla/README.md`.
- Real-world reflection (required deliverable, after the run):
  - Check in `tools/vla/REAL_WORLD_PROMPT.md` with the exact question: "Based on this playthrough, could you emulate this in the real world? If not, what would be needed to gain the skill?"
  - After the VLA run passes, the implementing agent reviews the actual screenshots/summary and writes `docs/VLA_EMULATION_ASSESSMENT.md`: what was observed and done, a direct verdict (no — scripted coordinate playback, no embodiment, no wire stripping/clamping/lever actuation, no force/torque/continuity/voltage/thermal sensing, no grounding in a learned visual policy, no electrical safety/lockout/code authority), the concrete task breakdown mapped to real hardware, and what would be needed to gain the skill (real workspace and tools, manipulator/hand with tool actuation and force control, cameras + visual/tactile policy, demonstrations/teleop training data, simulation-to-real benchmark, safety interlocks and supervisor, verification with meter/insulation tester). Link it from `tools/vla/README.md`, `README.md` and `docs/PLAYTEST.md`.

## Ordered implementation checklist

1. Branch `feat/playtest-feedback` from `origin/main` (branch protection is strict: rebase/merge main if it moves before merging). Do not use MCP `run_project` before exports; use Playwright.
2. Add `game/core/units.gd` + `game/tests/test_units.gd`; wire `run_unit_tests.gd`. Update level copy, `electrical.json` display names, `workshop.gd` HUD, `Main.gd` results; add SI copy-guard test.
3. Add `house_status()` + `house_breaker` fields in `workshop_state.gd`/`levels.gd` + tests (`test_workshop_state.gd`): off/connected/powered transitions for `deep_microgrid`, powered at completion for `microgrid` and replicas.
4. Rework house drawing in `board_view.gd` and adjust house/neighbour geometry + `board_size` where needed; `queue_redraw` on state changes. Add house status badge/lighting; keep snow cap, labels, reduced motion.
5. Add `game/core/view_frame.gd` + `game/tests/test_view_frame.gd`; integrate camera transform, coordinate conversion, screen-space hit targets, culling, auto-frame, background pan, wheel zoom, Recenter chip in `board_view.gd`/`workshop.gd`.
6. Add `actionable_nodes()` and relevance gating in `workshop_state.gd`, `board_view.gd`, `workshop.gd`; verify non-active nodes are inert/dimmed and overlays disable board input.
7. Make `Levels.by_id`/metadata lazy and update `Main.gd`/`workshop.gd` callers; ensure only launched level is constructed.
8. Add `VlaBridge` (`?vla=1` read-only snapshot) and wire title/workshop/modal/board screen rects; verify normal web build has no bridge output without the query param.
9. Rewrite `tools/vla/run_vla.mjs` for all 7 levels with assertions + screenshots; update `tools/vla/README.md`; run locally against exported build and visually inspect key screenshots (off/connected/powered houses, `3.6 kW` on microgrid/deep microgrid, camera framing in deep levels, only-active highlighting).
10. Write `tools/vla/REAL_WORLD_PROMPT.md` and `docs/VLA_EMULATION_ASSESSMENT.md` based on the actual playthrough evidence.
11. Update `docs/PLAYTEST.md` checkboxes for lit houses, kW display, inactive-target gating, camera framing; update `CHANGELOG.md`, `DESIGN.md`, `SPECIFICATION.md`, `ROADMAP.md`, `docs/SESSION_LOG.md`, version `0.2.0` in `game/core/game_info.gd`, `game/project.godot`, `game/core/data/electrical.json`, `SPECIFICATION.md`.
12. Validate locally: unit tests, headless E2E, standard-Godot Web export, `tools/ci/web_smoke.mjs`, full VLA, `uvx pre-commit run --all-files`, local OpenGrep. Fix all failures; inspect export has no `mcp_interaction_server.gd`.
13. Commit, push, open PR, wait for all four required CI checks green, squash-merge (keep branch up to date with `main` first so strict checks pass).
14. Release `v0.2.0` (new immutable tag, never reuse/delete an old release): refresh `tools/store/sources/` screenshots from the new VLA run (lit houses / new HUD), run `node tools/store/render_itch_assets.mjs`, create `cold-start-web-v0.2.0.zip`, upload zip + 7 screenshots + 3 store images + 4 promo images in one `gh release create`, verify assets, and comment the release URL on issue #2.

## Validation / acceptance

- Unit tests: `godot --headless --path game --script res://tests/run_unit_tests.gd` — includes units formatting, house status, view-frame math, relevance gating, SI copy guard.
- E2E: `godot --headless --path game -- --e2e` — `E2E_SMOKE_OK`; every level solved and thawed.
- Export: `~/.local/bin/godot-std --headless --path game --export-release "Web" "$PWD/build/web/index.html"`; smoke script passes.
- Full VLA: all 7 levels completed, assertions pass, no console errors, screenshots reviewed by the agent; house states and `3.6 kW` visible in screenshots.
- Lint/security: pre-commit all-files + OpenGrep pass; no brand names, no secrets; docs current.
- Visual acceptance: an off house has dark windows + `NO POWER`; a connected deep-microgrid house shows `CONNECTED`; a powered house has clearly yellow lit interior/windows + `POWER ON`; HUD/results show `1.2 kW`, `1.5 kW`, `3.6 kW`; only the current step's targets are bright/interactive; deep levels fit/frame without clipping on 720 x 1280; reduced motion makes camera moves instant.

## Risks and guardrails

- Layout/hit-target regressions when enlarging houses or adding camera transforms: keep 88 px screen-space touch targets, add no overlaps, inspect every level via E2E + VLA screenshots.
- VLA runtime increases in CI: poll state instead of fixed sleeps, keep timeouts bounded, total run target under ~3 minutes.
- Do not expose the VLA bridge in normal play or make it an input backdoor; read-only, query-gated, Web-only.
- Godot Web packs all scripts: lazy construction/culling is the realistic "dynamic load" win; do not promise asset streaming.
- No C#, no brand names, no red error surfaces, no new API keys; upload to itch.io remains manual and is not claimed as done.

## Out of scope

- Running an external hosted VLM/VLA model or API; building a physical robot; claiming the game or VLA is electrical-code compliant; adding voice/SFX, new levels or deep-house changes beyond the observations.
