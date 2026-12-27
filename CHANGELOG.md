# Changelog

All notable changes to this project are recorded here. Format follows [Keep a Changelog](https://keepachangelog.com/), and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.4.0] - 2026-12-27

### Added

- **Original background music:** three instrumental, secular winter-solstice tracks generated with Runware `minimax:music@2.6` and edited to seamless 78 s OGG Vorbis loops (`First Light Frost`, `Longest Night Workshop`, `Returning Sun`). No lyrics/vocals or religious motifs; fixed-order crossfading playlist on the Music bus.
- **Original interface sound effects:** seven short WAV cues generated with Replicate `stability-ai/stable-audio-2.5` (`ui_open`, `ui_toggle`, `ui_start`, `ui_pick`, `ui_ok`, `ui_error`, `ui_complete`), trimmed/faded and normalized; soft non-alarming error double-thud.
- **Audio runtime:** `game/core/audio_catalog.gd` catalog; `Sfx` autoload creates Music/SFX/Voice buses, loads three tracks, two crossfading music players and a three-player SFX pool, respects the Sound toggle (mute buses, pause/resume music, stop active SFX), and exposes `debug_snapshot()` for E2E. Voice prompts remain deferred.
- **Audio tooling and disclosure:** `tools/audio/generate_audio.py`, `prompts.json`, `audio_manifest.json` (prompts, seeds, provider IDs, durations, checksums; no keys), `tools/audio/README.md`; THIRD_PARTY_NOTICES, About & Legal, README and docs updated for AI-generated music/SFX. Keys are read from env vars only.

### Changed

- Sound setting copy now says it turns interface sound effects and background music on/off; voice prompts are not included.
- Version bumped to `0.4.0` across project metadata/data/CITATION/SPECIFICATION/About & Legal; unit tests now 87 (`test_audio_assets.gd`) and browser E2E checks audio loading, Sound toggle behavior and all seven cue names (98 screens). Store screenshot sources and itch/promo assets are refreshed from the v0.4.0 browser E2E run.
- itch.io uploads cleanup guidance: keep only the Butler-managed `html5` zip and remove stale manual uploads such as `cold-start-web-v0.1.0.zip`.

## [0.3.1] - 2026-12-27

### Fixed

- **About & Legal disclosure:** removed the implication that pre-made assets were used. The legal copy now states that all gameplay assets are original to this project, no pre-made assets are used, AI-assisted creation is disclosed on itch.io, and the displayed version matches `GameInfo.VERSION`.
- **Version consistency:** bumped `GameInfo.VERSION`, `project.godot`, `electrical.json`, `comms.json`, `CITATION.cff`, `SPECIFICATION.md` and the About & Legal screen to `0.3.1`; added unit guards for project/data/CITATION version agreement and About copy accuracy, plus a browser E2E check of the actual About & Legal modal at the title screen.

### Changed

- Version bumped to `0.3.1` for the About & Legal copy/version hotfix; browser E2E now records 98 screens including the About & Legal modal, unit tests total 82, and store screenshots/store assets are refreshed.

## [0.3.0] - 2026-12-27

### Added

- **Data/control layer in `microgrid` and `deep_microgrid`:** separate Ethernet (RJ45), RS-485 (Modbus RTU) and CAN data links on new controller, hybrid inverter, battery BMS and data monitor nodes, with data ports on the PCC, House 1 relay and transfer switch. `game/core/data/comms.json`, `game/core/data_layer.gd`, `DataLayer` validation (one cable per jack, matching media, data never on power terminals or lever connectors), telemetry readout (`PV 3.6 kW`, load, battery SoC, `50 A` limit, frequency) and results-modal `Data:` line. Four data routes per level; power and snow math unchanged.
- **Generated lever-connector hardware sprites:** `tools/art/generate_hardware_assets.py` writes original SVG sprites `game/assets/hardware/lever_{2,5}_{open,closed}.svg` (charcoal housing, translucent cover, copper contact cages, hinged amber levers and clamp feet); `BoardView` draws them at the existing connector geometry while preserving ports, ratings, hit rects, seating animation and reduced motion.
- **Breaker rating UX:** explicit `Breaker rating - choose one:` prompt and three 140 x 88 px `15 A / 20 A / 30 A` buttons visible immediately in Deep Wiring - One AC Load (and reopened on breaker tap); instruction shortened to fit two lines, including at 115% text. E2E checks prompt/button size, wrong 15 A rejection and 20 A acceptance.
- **Complete House Backup wording:** visible `Deep House` title/copy replaced by `Complete House Backup` / `Deep Wiring - Complete House Backup` / `House backup complete`; internal id `deep_house` stays stable. Added a copy-guard unit test against `Deep House`.
- Butler publishing job `publish-itch` in CI: after pre-commit, unit/E2E, Web export (browser smoke + browser interaction E2E) and SAST pass on `main`, a `v*` tag or manual dispatch, it downloads the `cold-start-web` artifact and pushes it to itch.io channel `html5` with `--userversion` from `game_info.gd` and `--if-changed`, using repository secret `BUTLER_API_KEY` and variable `ITCH_TARGET`. HTML5 channel tagging, page type, store assets, disclosure and jam submission remain manual itch.io steps.
- Fixed the stale screenshot count in `DESIGN.md` (86 distinct browser E2E screens; now 97 in v0.3.0).

### Changed

- Bumped version to `0.3.0` (`GameInfo.VERSION`, `project.godot`, `game/core/data/*.json`, `CITATION.cff`); results modal taller to fit the data telemetry line; intro/real-world copy shortened to fit the fixed intro card. Store screenshot sources refreshed from v0.3.0 browser E2E steps 02/09/96 and all itch/promo images re-rendered (`artifacts/itch/`).
- Browser interaction E2E now checks breaker prompt and 88 px rating buttons, Complete House Backup wording, four data links/media and telemetry on both data levels, `Data:` results lines, plus the existing camera, house, SI, drag and relevance checks (97 action screens); unit tests now include `test_data_layer.gd` and `test_assets.gd` (80 tests).
- Separated VLA evaluation from CI/CD E2E: the scripted Playwright runner is now `tools/e2e/run_browser_e2e.mjs` (functional runtime browser E2E), using `?e2e=1`, `window.__coldStartE2E`, `artifacts/browser-e2e/` and `browser-e2e-summary.json`; CI steps and artifact are renamed `cold-start-browser-e2e`. VLA evaluation is now documented as a separate manual/model-driven action for WHY/WHAT comprehension and instruction gaps, not a CI gate; added `tools/e2e/README.md`, `tools/vla/WHY_WHAT_PROMPT.md` and rewrote `tools/vla/README.md`.
- Migrated pre-commit secret scanning from Gitleaks v8.21.2 to Betterleaks (`betterleaks/betterleaks` v2.0.3, hook `betterleaks`).
- Kept the root `README.md` player-facing; moved developer setup, test commands, CI/browser E2E, VLA boundary and publishing instructions into `docs/DEVELOPMENT.md`.

## [0.2.0] - 2026-12-27

### Added

- Lit house power states: `WorkshopState.house_status` (`off` / `connected` / `powered`), `house_breaker` links in Deep Microgrid, `NO POWER` / `CONNECTED` / `POWER ON` badges, amber interior, halo and bright yellow mullioned windows, wider/taller house nodes and adjusted Microgrid geometry.
- SI unit formatter `game/core/units.gd` with tests: player-facing power now shows `400 W`, `1.2 kW`, `1.5 kW`, `3.6 kW` in HUD, results, level labels/intros/done text and heater data names; copy-guard test forbids raw 1000/1200/1500/3600 W strings.
- Board camera `game/core/view_frame.gd` (pure framing math, tests): frames active targets per step, fits content on completion, background pan, mouse-wheel zoom, Recenter chip, clipped drawing, screen-space 88 px hit targets and visible-rect culling.
- Relevance gating: `WorkshopState.actionable_nodes()` and Workshop snapshots; non-active nodes are dimmed and inert, overlay buttons only, results modal hides the card/bottom bar and disables the board, `breaker options` remain visible after tapping the breaker, and `Why?` hides when no term applies.
- Lazy level construction: `Levels.by_id` builds only the requested level and `Levels.ids` / `Levels.meta` drive menus/results.
- Full-game scripted browser VLA (`tools/vla/run_vla.mjs`, read-only `?vla=1` feed): plays all 7 levels with 86 action screenshots, including a background pan/wheel-zoom/Recenter camera check, a drag route, wrong 15 A breaker rejection then 20 A, house off/connected/powered checks, SI power assertions, off-target click assertion and active-button checks; `tools/vla/REAL_WORLD_PROMPT.md` and `docs/VLA_EMULATION_ASSESSMENT.md` record the real-world emulation question and answer.
- Store and promo screenshot sources refreshed from the v0.2.0 VLA run (lit houses, kW HUD); `tools/store/README.md` updated.

### Fixed

- Tapping the AC breaker in a breaker-sizing step no longer hides the 15 A / 20 A / 30 A buttons behind the error text.
- Board drawing is clipped inside its viewport so a zoomed/panned camera never overlaps the HUD or instruction card.
- Reopening the results/deep menu replaces modal children immediately so button/heading names stay stable.

### Changed

- Version bumped to `0.2.0` (`GameInfo.VERSION`, `project.godot`, `electrical.json`, `CITATION.cff`); `SPECIFICATION.md`, `DESIGN.md`, `ROADMAP.md`, `docs/PLAYTEST.md`, `docs/SESSION_LOG.md`, `tools/vla/README.md` and README updated.
- Initial repository configuration for Devs That Jam DTJ36 #33: Godot 4.8 GDScript project in `game/` (engine-free rules core in `game/core/`, headless unit-test runner and E2E smoke in `game/tests/`), GitHub Actions CI, pre-commit suite, Renovate config, and owned-repository baseline documents.
- Title screen shell with Start placeholder, Settings (reduced motion, sound, high-contrast wire labels, larger text, each explained), About and Legal screen, and glossary of 20 starter terms.
- Portrait 720 x 1280 project settings, GL Compatibility renderer, no-threads Web export preset, input actions, autoloads (`AppState`, `Settings`, `Glossary`, `Sfx`).
- Headless unit tests (`godot --headless --path game --script res://tests/run_unit_tests.gd`) and E2E smoke (`godot --headless --path game -- --e2e`).
- Engine-free rules core (`game/core/`): electrical rules (one voltage class per connector, one conductor per port, polarity, connector rating, wire ampacity with the 125 percent continuous-load margin, breaker coordination, series-string math, islanding), deterministic snow-melt math, sourced data tables (`game/core/data/electrical.json`), and seven levels: First Light, House Backup, Microgrid plus Deep Solar Panel, Deep Heater Load, Deep House and Deep Microgrid.
- Workshop UI: title, Deep Wiring menu, workshop HUD (timer, power, snow melt), instruction card with `Why?` term explainer, intro card with an "In the real world" note per level, seating animation, results modal, glossary drawer (27 entries), pause overlay and settings.
- Flat 2D drawing of recognisable real hardware: PV panels with cell matrix, aluminium frame and factory leads with PV cable couplers; charcoal lever connectors with hinged amber levers, clamp ports, test slot, strip length and rating print; DIN-rail miniature circuit breaker; rotary DC isolator; enclosed grid-tie and transfer switches; hybrid inverter with heatsink fins, display and terminals; battery with terminals and state-of-charge bars; convector heater; junction box; houses with snow and lit windows when powered.
- Wire role tags (`PV+`, `PV-`, `L`, `N`, `PE`, `BAT+`, `BAT-`) on fan lines, cable gauge captions (`2 x 10 AWG`), and `docs/RESEARCH.md` plus `docs/ART_DIRECTION.md`.
- Scripted VLA interaction runner (`tools/vla/run_vla.mjs`) driving the exported browser build with screenshots at each action; wired into the `web-export` CI job with uploaded artifacts.
- itch.io store and promo image renderer (`tools/store/render_itch_assets.mjs`) that turns three real gameplay screenshots in `tools/store/sources/` into the page banner, frost background, embedded background, social media image, favicon, 21:9 wide cover and transparent horizontal logo; usage and placement documented in `tools/store/README.md` and `docs/ART_DIRECTION.md`.

### Changed

- Switched the Godot project from C# to GDScript after the configuration spike: Godot 4.8 stable mono refuses Web export (`Exporting to Web is currently not supported in Godot 4 when using C#/.NET`), and the mono template archive ships no web templates. Browser playability is a hard requirement, so the game uses GDScript and the standard Godot 4.8 build for tests and Web export. Rationale recorded in `DESIGN.md`.
- Repository renamed to `RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop`; docs, badge and citation URLs updated.

[0.4.0]: https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/compare/c9a3f32...v0.4.0
[0.3.1]: https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/compare/8e7e113...v0.3.1
[0.3.0]: https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/compare/v0.2.0...8e7e113
[0.2.0]: https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/compare/v0.1.1...v0.2.0
[Unreleased]: https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/compare/v0.4.0...main
