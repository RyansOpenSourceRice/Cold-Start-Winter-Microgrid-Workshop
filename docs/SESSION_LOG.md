# Cold Start — Session Log & Compaction Anchor

Keep this file short and append-only-ish. Copy to `docs/SESSION_LOG.md` in the repo during implementation so it travels with the project. **Never write tokens, API keys, PATs or `.env` contents here.**

- Project: `2d-solar-microgrid-wiring-tutorial-game-jam` → game title **"Cold Start: Winter Microgrid Workshop"**
- Jam: Devs That Jam DTJ36 #33, theme Modern Simulation + Winter; submissions close **Sun 27 Dec 2026 23:00 UTC**; started late (~20 h left at 02:35 UTC 27 Dec).
- Repo: GitHub `RyansOpenSourceRice/2d-solar-microgrid-wiring-tutorial-game-jam`; worktree branch `initial-configuration`; Apache-2.0; initial commit has only `README.md`, `LICENSE`, `.gitignore`.
- Main plan file: `.kilo/plans/1798337165045-cold-start-jam-plan.md`
- This log: `.kilo/plans/1798337165045-cold-start-session-log.md`

## Status

- [x] Planning conversation (plan mode; no source files changed, no commands that mutate state run)
- [ ] Phase 0 initial configuration (see main plan; not started)
- [ ] Phase 1 research
- [ ] Phase 2 core simulation
- [ ] Phase 3 interaction layer
- [ ] Phase 4 game layer (snow melt, deep modes)
- [ ] Phase 5 polish
- [ ] Phase 6 uploads / jam submission
- [ ] Phase 7 voice/SFX (blocked on user naming providers/models)

## Decisions from the user (planning Q&A)

1. **Standards scope:** The dated "no game jam until 2027-01-16" rule in `ryans-video-games` is outdated (user: did not account for 2D not hitting 3D limits; Godot MCP + Godot C# solve many issues). Override it. Create **jam minimum + core CI + full §29 baseline**. Use **Godot C#**.
2. **3×3×3 scale:** User: 2 minutes minimum felt low; make it fun at the 2-minute mark for reviewers, **4 minutes minimum** overall. Use **teach one unit, replicate the rest** across 3 houses/grid and 3 microgrids. Concern: avoid one "giant bus" that solves everything; simulate real microgrid complexity for people who stay (actionable skills). Deadlines: 36 h jam, ~20 h left.
3. **Accounts/keys:** User approved `gh login` and GitHub MCP; asked what butler is. Decision so far: `gh` CLI auth (user completes device flow) + GitHub MCP; **manual itch.io uploads** (no butler) unless user later supplies an itch.io API key. VLA locally via Godot MCP tools; optional model-driven VLA only if `OPENROUTER_API_KEY` is supplied.
4. **Jam-cut scope:** "One deep solar panel, one deep heater (load), one deep house, one deep microgrid. And maybe a tiny bit more features that help with stuff beyond theory to practical considerations if time remains." So four deep modes + 3-phase main path + snow-melt payoff are in the jam cut; extra practical tips stretch.
5. **Title:** "Cold Start: Winter Microgrid Workshop" — web check: base "Cold Start" is crowded on itch.io (≥12 projects incl. two winter survival games); exact full phrase returned no matching project. Keep full title; flag the crowding.

## Environment facts / gotchas

- Godot: `/usr/local/bin/godot` → Godot **4.8.stable.mono.official** (`Godot_v4.8-stable_mono_linux.x86_64`). Godot MCP connected (compact mode, 170 ops: `create_project`, `modify_project_settings`, `create_csharp_script`, `dotnet_build`, `game_*`, `validate_scripts`, `get_project_diagnostics`, …). No project exists in repo yet.
- Export templates **not installed**: `~/.local/share/godot/export_templates` missing → must download `Godot_v4.8-stable_mono_export_templates.tpz` before any Web export. C# Web export is the top technical risk; spike first, GDScript fallback documented in `DESIGN.md`.
- .NET: `/usr/bin/dotnet` → `/usr/lib64/dotnet/dotnet`; SDK version unverified (bash calls for `dotnet --version` were blocked in plan mode). Godot 4.8 mono needs a matching SDK (verify at implementation).
- `gh`: **not installed**, no `~/.config/gh`. No `apt-get`; `curl`, `tar`, `unzip`, `~/.local/bin` (on PATH) available. Install via official tarball; `gh auth login --web` needs the user.
- Docker: **absent** (no binary, no `/var/run/docker.sock`). Global `~/.config/kilo/kilo.jsonc` has `mcp.github` running `docker run ghcr.io/github/github-mcp-server …` → never connects, which is why no `github_*` tools exist in this session. Fix: install native `github-mcp-server` binary to `~/.local/bin`, switch the global entry to local stdio, keep the existing PAT env; do not copy config contents (contains live keys) into docs.
- Other tools: `firefox`, `node`/`npm`/`npx`, `uv` (use `uvx pre-commit`), `python3`, `curl` present. No `butler`, no `pre-commit` CLI, no chromium/playwright installed globally (CI can install Playwright/Firefox).
- Bash permission rules in this session are strict: commands with pipes/semicolons/`&&`/redirection are denied; many unlisted commands (e.g. `godot --version`, `git config`) are blocked and need approval or the MCP equivalent.
- Git remote `origin` = `https://github.com/RyansOpenSourceRice/2d-solar-microgrid-wiring-tutorial-game-jam.git`.

## Preferences that bind this project

- Source: GitLab `RyansOpenSourceRice/ryans-agentic-coding-preferences` (v52); local copy `/home/user/.config/kilo/skills/ryans-preferences/SKILL.md`; companion `ryans-video-games` (in the GitLab repo under `.agents/skills/ryans-video-games/SKILL.md`).
- Godot default engine + Godot MCP required; browser playability non-negotiable; CI/CD expected even for games; games ephemeral/libraries forever (extract reusable library post-jam if worth keeping).
- UX: 45 s hook, 2 min comprehension, demo required, modern web/mobile feel, every setting explained; fonts Overpass (UI readability), Lexend, Atkinson Hyperlegible (accessibility), OpenDyslexic opt-in. Gameplay surfaces: red = enemy only; blue = player; green = ally; yellow = unknown/attention.
- §29 owned-repo baseline: `README.md`, `CHANGELOG.md`, `MAINTAINERS.md`, `GOVERNANCE.md`, `CITATION.cff` (Ryan Glascock / ryansopensourcerice@yahoo.com in that file only), `ROADMAP.md`, `SECURITY.md`, `THIRD_PARTY_NOTICES.md` + in-app license screen, `DESIGN.md`, `SPECIFICATION.md`, `AGENTS.md` (four-lens validated, E2E standing rule), `.pre-commit-config.yaml` (reference: gitleaks v8.21.2, codespell v2.3.0, pre-commit-hooks v4.6.0), `renovate.json` (single file, pinDigests, dashboard, grouped/automerge), `corral.json` equivalent = C#/Godot project descriptor; root budget ≤ 8 files/dirs when possible (overflow documented in `DESIGN.md`).
- Required CI jobs: `pre-commit`, `test`, `sast` (OpenGrep); `container` (Trivy), `dynamic` (Nyx), `reliability` (Plumbline), `proof` (GNATprove) skipped with documented reasons where they do not apply. GitHub Actions format, top-level `permissions: contents: read`, actions pinned by SHA.
- Testing hierarchy required by user: (1) Unit, (2) CI/CD E2E, (3) VLA Interaction, (4) Human Interaction.
- Git identity: commits use `RyansOpenSourceRice` + GitHub noreply; first name only in shared artifacts; AI use + pre-made assets disclosed on itch.io page and jam form.

## User's game requirements (from initial brief)

- 2D, portrait **720 wide × 1280 tall**; built in Godot for **Mobile Web + Desktop Web** and ideally CI/CD (browser builds preferred by jam).
- Theme: Modern Simulation + Winter. More interactive than a PowerPoint, less than a normal game.
- Train end user to wire solar microgrids, progressive:
  1. Solar → wall.
  2. Solar + battery + load.
  3. Grid / microgrid.
- Duration: hook at 2 min for reviewers, **4 min minimum**, max **10 min** (user updated minimum from 2 to 4).
- Connectors: lever-actuated splice connectors in the 5-port / 2-port style (generic names only: `lever connector`; no brand names, no "WAGO", no "MC4", etc.).
- Anything clickable: soothing slow-blinking **yellow** highlight around itself.
- Simulate wire positioning and connecting; **do not** simulate placing components.
- Multi-conductor plug-in (2-part or 5-part wire): simulate plugging in **all** conductors one by one. When routing wires wrapped/lashed as one big cable: treat and drag as **one wire**.
- Wires must be color- and size-accurate (gauge thickness, color roles). Include component names and tooltips explaining every name/term.
- Include text instructions for **every** move explaining what the user should do.
- Scale: **3 solar panels per house, 3 houses per grid, 3 microgrids** (27 panels) — main path uses teach-one-and-replicate.
- Game layer: melt snow with generated power from the microgrid.
- Phase plan: (1) prepare env/install gh, (2) research microgrid design & game components, (3) implement core, track with GitHub, (4) convert simulator → game (melt snow with power), (5) polish UX/UI, (6) sample uploads along the way to itch.io, (7) voice prompts/SFX only if time (provider/model to be named later).
- Sub-agents expected where useful. Avoid patented terms/products. Disclose AI use.

## Next actions (implementation agent)

1. Execute Phase 0 in the main plan (gh install + login, native GitHub MCP global install, .NET/Web-export spike, Godot scaffold, docs, CI, first PR).
2. Append a dated entry here (and in `docs/SESSION_LOG.md` once created) at the end of each phase: shipped, decisions, failures, next step.
3. Keep `.kilo/plans/1798337165045-cold-start-jam-plan.md` as the source of truth for scope and cut order.

## Implementation log

### 2026-12-27 ~02:05 UTC - Phase 0 initial configuration (in progress)

- Installed `gh 2.108.0` and `github-mcp-server 2.4.2` (checksum-verified) into `~/.local/bin`. Global `~/.config/kilo/kilo.jsonc` `mcp.github` switched from the Docker entry (Docker absent here) to the native stdio binary, keeping its existing PAT environment; GitHub MCP tools will appear in a fresh session. `gh auth login` device flow started in background; user has not completed it yet.
- Godot 4.8 stable confirmed. Downloaded the standard 4.8 export templates and extracted only the `web_*` templates to `~/.local/share/godot/export_templates/4.8.stable/`; the mono templates archive has no web templates. Installed the standard `Godot_v4.8-stable_linux.x86_64` binary as `~/.local/bin/godot-std`.
- **Spike result (C# Web export):** Godot 4.8 mono refuses the export: "Exporting to Web is currently not supported in Godot 4 when using C#/.NET", and the standard templates refuse the C# project. Browser playability is non-negotiable, so the documented fallback was applied immediately: the Godot project is GDScript-only (`game/` with `autoload/*.gd`, `scripts/Main.gd`, `scripts/snowfield.gd`, `core/game_info.gd`, `tests/run_unit_tests.gd`, `tests/test_game_info.gd`). Removed the C# csproj/slnx/solution and C# tests; updated README, AGENTS.md, DESIGN.md, SPECIFICATION.md, CHANGELOG, ROADMAP, THIRD_PARTY_NOTICES and CI accordingly.
- Verified locally: headless unit tests 6/6 pass; headless E2E prints `E2E_SMOKE_OK`; Web export produces `index.html/index.js/index.wasm/index.pck`; Playwright Chromium smoke passes (canvas 720x1280, logs "Glossary loaded: 20 entries", no page errors); title screen screenshot saved to `artifacts/web-smoke.png` (gitignored). `uvx pre-commit run --all-files` passes (gitleaks, codespell, hygiene).
- Title screen shell: title, tagline, Start placeholder, Settings (4 explained options), About/Legal, version/disclaimer, code-drawn winter snowfield.
- Next: finish `gh auth login`, push `initial-configuration`, open PR, watch CI, create labels/issues, tag `v0.0.1-config` with the web zip for the itch.io draft page; then Phase 1 research sub-agents.

### 2026-12-27 ~03:50 UTC - Phases 1-4 workshop slice + real-world art blend

- Repository renamed by the maintainer to `RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop`; local `origin` URL, README badge and CITATION URLs updated. GitHub authentication (`gh auth login` device flow) was still awaiting the maintainer at this point, so nothing has been pushed yet.
- Research (R1) and art direction (R2) sub-agent outputs landed in `docs/RESEARCH.md` and `docs/ART_DIRECTION.md`; `game/core/data/electrical.json` now backs connector ratings (30 A / 600 V, 13 mm strip), wire gauges, breaker ratings, panel and heater values.
- Core + levels: `game/core/electrical.gd`, `snow.gd`, `workshop_state.gd`, `data.gd`, `levels.gd`; 7 levels (`first_light`, `house_backup`, `microgrid`, `deep_panel`, `deep_heater`, `deep_house`, `deep_microgrid`). 56 unit tests pass; every level solves and thaws snow.
- UI: full workshop, deep menu, glossary drawer (27 entries), settings, pause, results, seating animation and errors. Fixed modal bounds, hint wrapping and deep-microgrid label overlap.
- Real-world art blend per maintainer feedback: flat 2D drawings of recognisable hardware (cell-matrix panels with frames and factory PV leads/couplers, hinged-lever connectors with ports, print and test slot, DIN-rail breaker, rotary DC isolator, enclosed PCC/transfer switches, hybrid inverter, battery, convector heater, junction box, powered houses), always-on wire role tags and gauge captions, and an "In the real world" note on every level intro card.
- Added browser VLA scripted run `tools/vla/run_vla.mjs` (screenshots every action, 9 distinct screens, no page errors) and wired it into `web-export` CI with artifact upload. Added `docs/PLAYTEST.md`.
- Removed the Godot MCP injected `mcp_interaction_server.gd` from the Web build path (the MCP injects it only while its project run is active); re-exported clean and re-ran smoke + VLA with no errors.
- Next: `gh auth login` completion, push branch, open PR, watch CI, create labels/milestones/issues, tag `v0.1.0` web zip, create itch.io draft page and submit before 2026-12-27 23:00 UTC.

### 2026-12-27 ~04:05 UTC - GitHub upload, CI green, release

- Maintainer completed `gh auth login`; `gh auth setup-git` configured. Pushed branch `initial-configuration`, opened PR #1, fixed OpenGrep SAST finding in `renovate.json` (`minimumReleaseAge: "7 days"` on package rules with `matchPackageNames`), all four CI jobs passed (pre-commit, unit/E2E, sast, web export incl. browser smoke + scripted VLA), squash-merged to `main` (merge commit `d538f54`).
- Post-merge CI run on `main` passed. Created milestone `DTJ36 #33 jam` (due 2026-12-27 23:00 UTC) and issues #2 (itch.io upload + jam submission), #3 (voice/SFX), #4 (human playtest), #5 (practical polish).
- Published release `v0.1.0-web` at https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/releases/tag/v0.1.0-web with `cold-start-web-v0.1.0.zip` (9.9 MB, from `build/web`) and 7 gameplay screenshots (`screenshot-01-title` ... `screenshot-07-results`). Note: GitHub immutable releases reject reusing a tag name, so the release tag is `v0.1.0-web`.
- itch.io upload and jam form remain manual (no itch.io API key): use the release zip and screenshots, disclose AI use and pre-made assets, submit before 23:00 UTC.

### 2026-12-27 ~06:30 UTC - Playtest feedback: lit houses, SI units, relevance gating + camera, full-game VLA (v0.2.0)

- Maintainer's first-playthrough observations addressed on branch `feat/playtest-feedback`: houses did not read as on/off, power showed `3600 W` instead of SI, inactive things remained clickable, and a full-game VLA playthrough with a real-world emulation question was requested.
- Units: added `game/core/units.gd` + `test_units.gd`; HUD/results/level copy/data names now show `400 W`, `1.2 kW`, `1.5 kW`, `3.6 kW`; copy-guard unit test bans raw 1000/1200/1500/3600 W strings.
- Houses: `WorkshopState.house_status` returns `off`/`connected`/`powered`; Deep Microgrid houses map `house_breaker` (`br_h1..3`); `BoardView` draws `NO POWER`/`CONNECTED`/`POWER ON` pills, warm interior, bright yellow mullioned windows and halo when powered, and houses were enlarged (Deep Microgrid 112 x 100; Microgrid rows re-spaced, snow zones moved).
- Relevance + camera + lazy load: `WorkshopState.actionable_nodes()`, `ViewFrame` framing/offset clamp math (`view_frame.gd` + tests), clipped transformed board drawing, pan on empty board drag, mouse-wheel zoom, Recenter chip, 88 px screen-space hit targets, visible-rect culling, half-alpha inactive nodes, overlay-only buttons, results modal hides card/bottom bar and disables board, fixed breaker-tap hiding rating buttons, `Levels.by_id` constructs only the requested level and `Levels.ids`/`meta` drive menus.
- VLA: `tools/vla/run_vla.mjs` now plays all 7 levels (3 main + 4 deep) with real canvas clicks/drags and one drag route, uses a read-only `?vla=1` snapshot feed (`window.__coldStartVla`) published from `Main.gd`, captures 86 distinct screenshots, checks camera background pan, mouse-wheel zoom and Recenter, SI power, house states, wrong-15 A-breaker rejection then 20 A, off-target click inertness, active buttons, snow thaw and results. Final passing run: `ok: true`, 73 checks, 7 levels in order, 86 distinct screens, no log/page errors.
- Real-world reflection: `tools/vla/REAL_WORLD_PROMPT.md` records the question; `docs/VLA_EMULATION_ASSESSMENT.md` records the verdict (not real-world ready: scripted browser agent, no embodiment, stripping/clamping/tools, measurement/safety loop, or demonstrations) and the skill-acquisition plan (safety boundary, hardware kit, robot/tools, perception/verification, teleop demos + policy training, supervision).
- Version bumped to `0.2.0` (game_info, project.godot, electrical.json, CITATION.cff); CHANGELOG, DESIGN, SPECIFICATION, ROADMAP, PLAYTEST, README, tools/vla/README and store source table updated. Store source screenshots refreshed from the new VLA run; store/promo assets re-rendered.
- Local validation on final tree: 71 unit tests pass, E2E `E2E_SMOKE_OK`, clean standard-Godot Web export (no MCP script), browser smoke passes, full-game VLA passes (7/7 levels, 73 checks, 86 distinct screens, no errors), pre-commit passes, OpenGrep no findings. Store sources refreshed from final VLA steps 02/09/85 and all 7 store/promo images re-rendered.
- Release `v0.2.0`: https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/releases/tag/v0.2.0

### 2026-12-27 ~08:15 UTC - Butler publishing to itch.io

- Maintainer supplied the itch.io project URL `https://ryansopensourcerice.itch.io/cold-start-winter-microgrid-workshop` and a `wharf` API key; key stored only as GitHub Actions secret `BUTLER_API_KEY` (never written to repo/docs/logs); repository variable `ITCH_TARGET=ryansopensourcerice/cold-start-winter-microgrid-workshop`.
- Added `publish-itch` job to `.github/workflows/ci.yml`: runs after all four CI jobs on `main`, `v*` tags or manual dispatch, downloads `cold-start-web` into `build/web`, installs Butler from broth, and pushes to channel `html5` with `--userversion` from `game_info.gd` and `--if-changed`, using `BUTLER_API_KEY`. `actions/download-artifact` pinned to `v7.0.0` SHA; `on.push.tags` now includes `v*`.
- Local validation before merge: 71 unit tests pass, E2E `E2E_SMOKE_OK`, clean standard-Godot Web export (9 files, `index.html` root), pre-commit passes; Butler `push-preview` confirms target access and 9 new entries on channel `html5`.
- Docs updated: AGENTS upload rule, DESIGN static hosting/Butler rationale, SPECIFICATION CI contract, ROADMAP, README publishing section, CHANGELOG Unreleased.
- PR #9 merged to `main` (`ec08d0b`); main CI run `52080252684` passed all four checks and the `publish-itch` job. Butler pushed `build/web` (31.01 MiB, 9 files) to channel `html5`; upload `#22014610`, build `#2911271`, user version `0.2.0`, build processed successfully (`butler status`). `butler push-preview` confirms the remote build matches the exported build.
- Public page `https://ryansopensourcerice.itch.io/cold-start-winter-microgrid-workshop` still returns 404 (draft/unpublished). Remaining manual itch.io steps: set project type HTML, tag channel `html5` HTML5 / Playable in browser, configure the 720x1280 embed, upload screenshots/store/promo images from release `v0.2.0`, add AI/pre-made-asset disclosure, publish the page, and submit the DTJ36 #33 jam form before 2026-12-27 23:00 UTC.

### 2026-12-27 ~08:35 UTC - VLA evaluation separated from CI/CD E2E; Betterleaks

- Maintainer clarified: VLA is a separate action from CI/CD E2E testing and is about catching WHY or WHAT gaps (comprehension, instruction, terminology, conceptual/safety framing), not functional runtime gaps.
- Renamed the deterministic Playwright runner `tools/vla/run_vla.mjs` to `tools/e2e/run_browser_e2e.mjs`; `Main.gd` feed is now `?e2e=1` / `window.__coldStartE2E`; outputs are `artifacts/browser-e2e/` and `browser-e2e-summary.json`; CI steps and artifact are `cold-start-browser-e2e`. `web-export` and `publish-itch` gate only on this functional browser E2E, not on VLA evaluation.
- Rewrote `tools/vla/README.md` as the separate VLA evaluation methodology, updated `tools/vla/REAL_WORLD_PROMPT.md`, added `tools/vla/WHY_WHAT_PROMPT.md`, `tools/e2e/README.md`, and updated `docs/VLA_EMULATION_ASSESSMENT.md`, AGENTS, DESIGN, SPECIFICATION, ROADMAP, README, PLAYTEST, store README, CHANGELOG. VLA evaluation is manual/model-driven, optional, and never a CI gate; no model/API keys added.
- Migrated `.pre-commit-config.yaml` secret detection from Gitleaks v8.21.2 to Betterleaks (`betterleaks/betterleaks` v2.0.3, hook `betterleaks`) per maintainer preference; no `.gitleaks.toml` exists, Betterleaks reads one natively if added.
- Trimmed root `README.md` to end-user/player content (play link, lessons, controls, safety, disclosure, license) and moved developer/CI/publishing/planning details to `docs/DEVELOPMENT.md`.
- Local validation on this tree: 71 unit tests pass, `E2E_SMOKE_OK`, clean standard-Godot Web export, browser smoke passes, full browser interaction E2E passes (86 distinct screens, 0 failures), `uvx pre-commit run --all-files` passes with Betterleaks, OpenGrep no findings.

### 2026-12-27 ~10:55 UTC - Complete House wording, data layer, lever sprites, breaker rating UX (v0.3.0)

- Maintainer TODO items addressed on branch `feat/complete-house-data-layer-lever-art`: verify Deep Wiring - One AC Load with CI/CD and VLA, make the 15/20/30 A breaker choice obvious, stop calling the house backup "Deep House", add a data communication layer to the microgrid, and replace the software-looking lever connector with realistic hardware art.
- **Breaker rating UX:** `deep_heater` and `deep_house` instruction-card steps now show an explicit `Breaker rating - choose one:` prompt and three `BreakerOption_15/20/30` buttons at 140 x 88 px from the moment the step starts; tapping the breaker keeps them visible; wrong 15 A choice rejects as undersized and hides options/prompt until the breaker is tapped again; 20 A advances. Instruction copy shortened to fit two lines; card height 172 px.
- **Complete House Backup:** visible `Deep House` title/phase/done text replaced by `Complete House Backup`, `DEEP WIRING - COMPLETE HOUSE BACKUP` and `House backup complete: ...`; internal id `deep_house` kept stable. Unit copy guard and browser E2E reject any visible `Deep House` wording.
- **Data layer:** added `game/core/data/comms.json` (ethernet/rs485/can, all `carries_power: false`), `game/core/data_layer.gd` validation (matching media, node `data_ports` capacity, one cable per jack, data-to-lever/power rejection), `Data.media_spec`, and `WorkshopState` data routing/links/telemetry. `microgrid` and `deep_microgrid` now have `board_size [720, 970]`, data-band nodes (`controller`, `inverter`, `battery`, `data_monitor`), data ports on `pcc`, `h1`/`transfer`, and four route steps each: controller->inverter Ethernet, inverter->battery CAN, inverter->PCC RS-485, controller->House 1 relay/transfer switch Ethernet. Data links never affect power, snow or lever seating.
- **Board/Main:** `BoardView` draws distinct data cables/tags/plugs, data port pills (including `ETH x2`), controller display, non-interactive data monitor (`Data offline`/`Data online` + telemetry), and a data drag preview; `Main.gd` results adds `Data: <telemetry>` and uses a fitted modal height; headless E2E verifies data links/telemetry. Glossary grew to 35 entries (data link, Ethernet, RS-485, CAN, telemetry, microgrid controller, smart meter, BMS).
- **Lever hardware art:** added stdlib generator `tools/art/generate_hardware_assets.py` and committed `game/assets/hardware/lever_{2,5}_{open,closed}.svg` plus `.import` files and `tools/art/README.md`. `BoardView._draw_connector` uses the generated sprites (charcoal housing, translucent cover, copper busbars/contact cages, hinged orange levers/clamp feet) while keeping existing mouth/mouth geometry, captions, test slot, hit rects and seating animation.
- **Docs/research:** added `docs/RESEARCH.md` section 6 on microgrid data/control layers (Ethernet, RS-485/Modbus, CAN, IEEE 1542-2018/UL 1741, PoE limits) with sources, updated ART_DIRECTION lever/data specs, DESIGN/RESEARCH/SPECIFICATION/ROADMAP/PLAYTEST/DEVELOPMENT/README/AGENTS, VLA WHY/WHAT prompt and v0.3.0 assessment notes (manual review, not a model-driven VLA run and not a CI gate), and store README/source screenshots.
- **Version/validation:** version bumped to `0.3.0` (`game_info.gd`, `project.godot`, `electrical.json`, `comms.json`, `CITATION.cff`, `SPECIFICATION.md`). Final local validation: 80 unit tests pass, `E2E_SMOKE_OK`, standard-Godot Web export (no MCP script), browser smoke passes, full browser interaction E2E passes 97 steps with 0 failures / no bad logs, `uvx pre-commit run --all-files` passes with Betterleaks, OpenGrep no findings. Store screenshot sources refreshed to v0.3.0 steps 02/09/96 and all 7 itch/promo images re-rendered. CI/CD still gates only functional E2E and publishing; VLA evaluation remains separate.

### 2026-12-27 ~13:00 UTC - About & Legal version/disclosure hotfix (v0.3.1)

- Maintainer feedback: About & Legal showed the wrong version number and implied pre-made assets were used even though all gameplay assets are original/in-repo.
- **Copy/version fix:** About & Legal now renders `Version %s` from `GameInfo.VERSION` and reads: all gameplay assets are original to this project; no pre-made assets are used; AI-assisted creation is disclosed on the itch.io page. Version bumped to `0.3.1` in `game/core/game_info.gd`, `game/project.godot`, `game/core/data/electrical.json`, `game/core/data/comms.json`, `CITATION.cff` and `SPECIFICATION.md`; CHANGELOG now has released `[0.3.0]` and `[0.3.1]` sections. README/AGENTS/DESIGN/ROADMAP disclosure wording updated.
- **Tests:** added `test_versions_match_across_project_metadata` and `test_about_legal_copy_is_accurate` in `game/tests/test_game_info.gd`; browser E2E opens About & Legal at the title screen, asserts `Version 0.3.1` and the no-pre-made-assets copy, captures `about-legal`, then closes back to title (98 steps total). Store sources refreshed from v0.3.1 E2E steps 03/10/97 and all 7 itch/promo images re-rendered; `tools/store/README.md` updated.
- **Local validation:** 82 unit tests pass, `E2E_SMOKE_OK`, standard-Godot Web export, browser smoke passes, browser interaction E2E passes 98 steps with 0 failures and no bad logs, `uvx pre-commit run --all-files` passes with Betterleaks. Merge PR/CI publish result to be recorded in final response.

### 2026-12-27 ~16:10 UTC - Winter-solstice music, interface SFX and audio wiring (v0.4.0)

- Maintainer named providers/models: Runware `minimax:music@2.6` for 3 calm, repeatable, secular winter-solstice instrumental tracks (no lyrics, no religious motifs) and Replicate `stability-ai/stable-audio-2.5` for SFX. Keys were provided for generation only via env vars; no key values are stored in the repo, and both should be rotated because they appeared in chat.
- **Music:** generated `First Light Frost`, `Longest Night Workshop`, `Returning Sun`; each processed from 2-3 minute raw clips to seamless 78 s loops (equal-power 2.5 s tail/head crossfade), OGG Vorbis stereo 44.1 kHz ~96 kbps, 931 KB / 886 KB / 941 KB (each under 1 MiB), around -19 to -20 LUFS. Fixed playlist order with crossfade in `Sfx`.
- **SFX:** generated 7 cues (`ui_open`, `ui_toggle`, `ui_start`, `ui_pick`, `ui_ok`, `ui_error`, `ui_complete`) with Replicate; trimmed/faded mono 44.1 kHz 16-bit WAV, 0.14-1.60 s, 12-141 KB, ~-16 LUFS where applicable; soft muted error double-thud.
- **Code:** added `game/core/audio_catalog.gd`; implemented `game/autoload/Sfx.gd` (Music/SFX/Voice buses, two crossfading music players, 3-player SFX pool, Sound toggle mute/pause/resume, `debug_snapshot`, stop-on-exit cleanup); `Main.gd` starts music, updates Settings copy/toggle callback and About AI-audio disclosure. Voice prompts remain deferred.
- **Tooling/metadata:** added `tools/audio/generate_audio.py` (stdlib+curl+ffmpeg; keys via stdin config/env only; bounded retries; verify mode), `tools/audio/prompts.json`, `tools/audio/audio_manifest.json` (prompts, seeds, IDs, durations, bytes, sha256; no keys) and `tools/audio/README.md`; `.gitignore` ignores `__pycache__`/`*.pyc`.
- **Tests/E2E:** added `game/tests/test_audio_assets.gd` (87 unit tests total); browser E2E now checks 3 tracks/7 cues/music playing, About Version 0.4.0 + AI-audio/no-premade copy, Settings Sound off/on mute/pause/resume and suppressed cues, all 7 cues exercised; still 98 screens. Local validation: 87 unit tests, `E2E_SMOKE_OK`, standard-Godot Web export (PCK 3.19 MB with audio), browser smoke, browser E2E 98 steps 0 failures/no bad logs, pre-commit/Betterleaks, OpenGrep.
- **Docs/version:** bumped to `0.4.0` in `game_info.gd`, `project.godot`, data tables, `CITATION.cff`, `SPECIFICATION.md`; updated CHANGELOG (`[0.4.0]`), DESIGN, SPECIFICATION (audio contract), ROADMAP, README, AGENTS, THIRD_PARTY_NOTICES, ART_DIRECTION, DEVELOPMENT, PLAYTEST, tools/audio README. Store screenshot sources refreshed from v0.4.0 E2E steps 03/10/97 and itch/promo assets re-rendered.
- **Merge/CI:** PR #13 merged as `4c58442`; post-merge main CI run `52175023613` passed all four checks and `publish-itch` pushed version `0.4.0` to channel `html5`. Release `v0.4.0` created with `cold-start-web-v0.4.0.zip`, 8 screenshots and refresh itch assets.
- **itch.io duplicate uploads:** dashboard shows old manual `cold-start-web-v0.1.0.zip` plus Butler-managed `cold-start-winter-microgrid-workshop-html5.zip`; manual cleanup is to delete the old manual zip and keep only the Butler HTML5 upload, and to avoid manually uploading release zips alongside Butler. Documented in DEVELOPMENT/ROADMAP/issue #2.
