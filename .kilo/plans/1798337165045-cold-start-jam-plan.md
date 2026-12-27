# Cold Start: Winter Microgrid Workshop — Jam Plan

## Context (verified 2026-12-27 02:2x UTC)

- Jam: Devs That Jam DTJ36 #33, theme **Modern Simulation + Winter**. Submissions close **Sun 27 Dec 2026 23:00 UTC** (≈20 h from now; late start). Browser games preferred; AI use and pre-made assets must be disclosed on both the itch.io page and the jam form.
- Repo: `RyansOpenSourceRice/2d-solar-microgrid-wiring-tutorial-game-jam` (GitHub, `origin` HTTPS), worktree branch `initial-configuration`, one commit: `README.md`, Apache-2.0 `LICENSE`, Godot `.gitignore`. **No Godot project yet.**
- Tools: Godot **4.8.stable.mono** at `/usr/local/bin/godot`; Godot MCP connected (170 ops incl. `create_csharp_script`, `dotnet_build`, `game_*`); `dotnet` at `/usr/bin/dotnet` (SDK version not yet confirmed); `firefox`, `node`/`npx`, `uv`, `curl`, `tar`, `unzip` present. **Missing:** `gh` (and no `~/.config/gh`), `butler`, `pre-commit` CLI (`uvx pre-commit` works), **Godot export templates** (`~/.local/share/godot/export_templates` absent), no `apt-get`, **no Docker** (no binary, no `/var/run/docker.sock`).
- Global Kilo config (`~/.config/kilo/kilo.jsonc`) already contains an `mcp.github` entry, but it runs `docker run ghcr.io/github/github-mcp-server …`; with Docker absent the server never connects (hence no GitHub MCP tools in this session). It also contains live API keys/PATs — never copy its contents into repo docs, plans, logs, or commits.
- Preferences (GitLab `RyansOpenSourceRice/ryans-agentic-coding-preferences`, v52 + `ryans-video-games`): user confirmed the dated "no game jam until 2027-01-16" rule is outdated and overridden; **full §29 baseline + jam minimum + core CI** all apply. Godot + Godot MCP required; browser-first; 45-second hook / 2-minute comprehension; modern web/mobile feel; every setting explained; E2E standing rule in `AGENTS.md`; red reserved for enemy in gameplay surfaces (use non-red for errors, e.g. amber/slate with icon + text); fonts Overpass (UI) with Atkinson Hyperlegible as accessibility toggle.
- Title check: **"Cold Start"** is used by many itch.io projects (≥12 on page 1, incl. two winter survival games); the exact phrase **"Cold Start: Winter Microgrid Workshop"** returned no project; "Thawline" has 2 existing projects. **Keep `Cold Start: Winter Microgrid Workshop`** as the unique full title and flag the crowded base name.

## Decisions locked

| Topic | Decision |
|---|---|
| Title | `Cold Start: Winter Microgrid Workshop` (`project.godot` `config/name`); repo/folder name unchanged |
| Engine / language | Godot 4.8 stable mono; **C#** for gameplay, UI scripts and core; pure C# core library + xUnit tests |
| Layout | `game/` = Godot project (own csproj, scenes, scripts, assets, export presets); `core/` = `ColdStart.Core.csproj` (no Godot deps); `tests/` = xUnit + Godot headless E2E; `tools/` = VLA/CI scripts; `docs/` = research/playtest; root = docs + config only |
| Viewport | 720×1280 portrait, `canvas_items` stretch, `keep` aspect, `gl_compatibility` renderer, no threads in Web export (itch-friendly), mouse↔touch emulation |
| Scope (jam cut) | 3-phase main path + snow-melting payoff + **four deep modes** (deep solar panel, deep heater load, deep house, deep microgrid); teach-one-unit-and-replicate at 3×3×3; extra practical tips only if time |
| Play time | Hook inside 45 s, understood by 2 min, target **4–7 min**, hard cap 10 min |
| Naming | No trademarks/products in game or repo: `lever connector (2-port / 5-port)`, `PV cable coupler`, `hybrid inverter`, etc. Generic technical terms (PV, AWG, breaker, string, PCC, islanding) defined in tooltips + glossary |
| Assets | All original, generated in-repo (SVG/vector textures + Godot drawing); OFL fonts bundled with their license files; audio deferred until provider/model names are supplied |
| Uploads | CI produces `cold-start-web-<version>.zip` artifact + GitHub Release asset; user drags it to itch.io manually (no butler) |

## Phase 0 — Initial configuration (first PR, do this first)

Sub-agent: implementation agent for repo files; user actions needed for `gh auth login`.

1. **Install GitHub CLI.** Resolve latest release via GitHub API, download `gh_*_linux_amd64.tar.gz` + `checksums.txt` with `curl`, verify SHA-256, extract to `~/.local/bin/gh`. Then user completes `gh auth login --hostname github.com --git-protocol https --web`; run `gh auth setup-git`. Accept: `gh --version`, `gh auth status`, `gh repo view RyansOpenSourceRice/2d-solar-microgrid-wiring-tutorial-game-jam` succeed.
2. **Install GitHub MCP globally (without Docker).** Resolve the latest release of `github/github-mcp-server`, download `github-mcp-server_Linux_x64.tar.gz` (confirm asset name) + checksums, verify, extract `github-mcp-server` to `~/.local/bin/github-mcp-server`. Edit the **global** `~/.config/kilo/kilo.jsonc`: replace the Docker-based `mcp.github` entry with a local stdio entry `command: ["/home/user/.local/bin/github-mcp-server", "stdio"]`, preserving its existing `environment` PAT/`GITHUB_READ_ONLY` values (do not duplicate the secret anywhere else; optionally add `GITHUB_TOOLSETS` to trim tools). No `docker` binary or daemon exists here, so the current entry cannot work. Accept: a fresh Kilo session lists `github_*` MCP tools and a read-only call against `RyansOpenSourceRice/2d-solar-microgrid-wiring-tutorial-game-jam` succeeds; if the existing fine-grained PAT lacks scopes, keep MCP read-only and use authenticated `gh` for writes, or have the user supply a new token in the global config only.
3. **GitHub tracking.** Create labels: `phase:config|research|core|interaction|game|polish|release`, `type:feature|bug|docs|test`, `priority:P0|P1|P2`, `area:electrical|ui|ci`; milestones per phase; one issue per task below, plus a tracking issue "Jam submission checklist" (deadline 23:00 UTC 27 Dec, AI disclosure, upload, jam submit, freeze after).
4. **Verify .NET + C# Web export spike (riskiest step, 15 min box).** Check `dotnet --list-sdks`; download `Godot_v4.8-stable_mono_export_templates.tpz`, verify checksum, extract to `~/.local/share/godot/export_templates/4.8.stable.mono/`; create throwaway C# project, export `Web` (no threads), confirm `index.html/index.js/index.wasm/index.pck` are emitted and the page serves. Install a matching .NET SDK into `~/.dotnet` or the wasm workload only if the export demands it. **Fallback if C# web export cannot be made to work:** move Godot scripts (and core math) to GDScript and record the decision in `DESIGN.md`; do not discover this at upload time.
5. **Godot scaffold (via Godot MCP where it edits scenes/settings).** `game/project.godot` + `ColdStart.csproj` targeting the verified .NET version; settings above; disable unused physics; audio buses `Master/Music/SFX/Voice`; InputMap `interact`, `cancel`, `pause`; autoloads `AppState`, `Settings`, `Sfx` (stub), `Glossary`; `game/scenes/Main.tscn` placeholder with title, "Start" button, version string; `icon.svg`; `export_presets.cfg` with "Web" preset and `build/web/index.html` output; `game/.gitignore` for `bin/`, `obj/`, `.godot/` as needed.
6. **Core/test scaffold.** `core/ColdStart.Core.csproj` referenced by `game/ColdStart.csproj`; `tests/ColdStart.Core.Tests` (xUnit); `ColdStart.sln`; one passing smoke test and one headless E2E smoke scene (`game/tests/E2E.tscn` run with `godot --headless --path game -- --e2e`).
7. **§29 baseline files at root** (root budget exceeded by required docs — record the exception in `DESIGN.md`):
   - `README.md` (flat-square badges, what it is, play link, run/test commands, AI disclosure, disclaimer "training aid, not electrical code — follow local code and a licensed electrician"), `CHANGELOG.md`, `MAINTAINERS.md`, `GOVERNANCE.md`, `CITATION.cff` (Ryan Glascock, ryansopensourcerice@yahoo.com, Apache-2.0, repo URL, version), `ROADMAP.md`, `SECURITY.md`, `THIRD_PARTY_NOTICES.md` (Godot MIT + engine third-party licenses; font OFL files; in-game About/Legal screen must list them), `DESIGN.md`, `SPECIFICATION.md`, `AGENTS.md` (validated subset: four-lens check, first-name-only, commit identity `RyansOpenSourceRice` + GitHub noreply, E2E standing rule, required commands, Godot MCP rule, no-trademarks rule, generic naming).
   - `DESIGN.md` must record: C# core/Godot shell split, teach-and-replicate + deep modes, no universal "giant bus" (every connector is local, AC/DC/phases/ground kept separate), deferred jobs (`container`, `dynamic`, `reliability`, `proof` skipped with reasons; LLM-driven VLA code is test-only, add Plumbline if it gains model code), root-budget overflow, web-only rationale, determinism (fixed-step simulation, seeded content, no physics).
   - `.pre-commit-config.yaml` mirroring the preferences reference (Gitleaks/Betterleaks, Codespell, `pre-commit-hooks`: trailing-whitespace, end-of-file-fixer, check-yaml, check-added-large-files, plus JSON check), with `-L` entries for domain words. `renovate.json` (single file: dependency dashboard, grouping, patch/dev automerge, `pinDigests: true`, schedule).
   - `.github/workflows/ci.yml`: top-level `permissions: contents: read`; actions pinned by SHA; jobs `pre-commit` (`uvx pre-commit run --all-files`), `test` (setup-dotnet, `dotnet test tests/ColdStart.Core.Tests`, Godot `--build-solutions`, headless E2E), `web-export` (Godot 4.8 mono + cached templates, export Web, upload artifact `cold-start-web-<sha>`), `sast` (OpenGrep). Skipped jobs documented in `DESIGN.md`.
   - `.gitignore` additions: `build/`, `TestResults/`, `*.zip`, `artifacts/`, `.godot/`, `bin/`, `obj/`.
8. **First runs.** `dotnet build`, `dotnet test`, headless E2E, Web export, `uvx pre-commit run --all-files`. Commit on `initial-configuration`, push, `gh pr create` against `main`, wait for `gh run watch` green, merge. Tag/release `v0.0.1-config` with the Web zip and create the itch.io **draft** page (title, tags Simulation/Educational/Winter/2D, portrait + mobile friendly, AI disclosure, "made during DTJ36 #33").
9. **History/continuity markdowns (compaction insurance).** Keep the session log at `docs/SESSION_LOG.md` (copy from `.kilo/plans/1798337165045-cold-start-session-log.md`), append a short entry at the end of every phase (what shipped, decisions, next step, open risks), and keep `CHANGELOG.md`, `DESIGN.md`, `SPECIFICATION.md`, `ROADMAP.md`, `docs/RESEARCH.md` current. Update the plan file checkboxes rather than relying on chat memory. Never write secrets/tokens into any markdown.

Acceptance for Phase 0: green CI on GitHub; `gh issue list` shows the phase issues; exported zip loads from a local HTTP server in Firefox (manually or via a Playwright smoke script); all baseline docs exist; GitHub MCP tools connected from the global config; session log saved.

## Phase 1 — Research & content data (parallel sub-agents)

- **Sub-agent R1 (electrical research, web):** write `docs/RESEARCH.md` + draft `core/data/*.json` with sources (NEC 2023 Art. 690/705/250/240/310, IEC equivalents, manufacturer-neutral lever-connector datasheets, typical residential hybrid-inverter architecture):
  - Topology: PV modules → DC string wiring → DC isolator/combiner → hybrid inverter ↔ battery (BMS) → AC critical-load panel → service panel → point of common coupling / grid-tie breaker with anti-islanding transfer; grounding/bonding path.
  - Wire table: type/role, color convention (PV+/PV−, AC hot/neutral/ground), gauge (AWG), ampacity and 80% continuous rule, breaker size (e.g. 120 V 1500 W heater → 12.5 A → 12 AWG / 20 A breaker), battery cable gauge.
  - Connector table: 2-port and 5-port lever connectors, voltage/current rating (e.g. 32 A / 600 V class — confirm), strip length (~11 mm), lever open/closed, test port, max conductors; wire combinations allowed.
  - Glossary of every term the UI will show (plain-language definition + one-line "why it matters"), each with tooltip text.
  - Explicitly: generic names only, no brand strings anywhere.
- **Sub-agent R2 (UX/art direction), in parallel:** `docs/ART_DIRECTION.md` — 720×1280 portrait screen map (top HUD / workshop canvas / bottom instruction card), winter navy/ice palette with yellow attention highlight (slow, soothing blink ~2 s period, non-strobing), component/wire visual specs, touch target ≥ 88 px, type scale, copy tone, tooltip conventions, list of SVG assets needed.
- Main agent reviews both for accuracy and convert numbers into `SPECIFICATION.md` tables; any disputed number gets a test + source line.

## Phase 2 — Core simulation (C#, no Godot deps)

- Model: `GridWorld → Microgrid[] → House[] → SolarPanel[]`, `Battery`, `HybridInverter`, `AcLoadPanel`, `HeaterLoad`, `GridTie`, `Connector(portCount, rating, ports[])`, `Conductor(role, gauge, color, current)`, `CableBundle(route + conductors)`, `Terminal/Node`.
- Rules engine: typed terminals (PV DC +/−, battery DC +/−, AC line/neutral/ground); polarity; AC/DC mismatch; port exclusivity and port count; connector current rating vs summed conductor current; wire ampacity vs current (from data tables); breaker coordination; series-string math for 3 panels (voltage adds, current stays); power balance PV → load → battery → grid; islanding when grid absent. No "giant bus": every splice is a point-to-point connector object.
- Step/tutorial engine: ordered steps per phase with `instruction` text, `target` id (for the yellow highlight), `validate(action)` returning success or a plain-language reason tied to a glossary term. Component placement is never a step.
- Snow-melt model: delivered power per tick accrues melt progress per zone; deterministic fixed step; stall/fault states; win/lose evaluation.
- Tests (xUnit, written first where practical): every rule above, both good and bad wiring; connector 2/5-port seating counts; bundle routing counts as one cable; string math; phase progression; snow melt math; no step can pass with a missing conductor.

## Phase 3 — Interaction layer (Godot, C#)

- Canvas: fixed components (no placement), draggable wire/bundle routes between terminals; drag snap to target terminal; route drawn as **one cable/bundle** while dragging (jacket/lashing visual), then at the lever connector the conductors fan out and **all used ports seat one by one** (2-port = 2 wires, 5-port = all used wires) with lever close and optional tug-check animation. Animation skippable and driven by tween/state machine, logic validated by `core`.
- Yellow highlight: slow-blinking yellow rounded outline around the next clickable target only; stops when the action is correct; respects the "reduced motion" setting (steady outline instead of blink).
- Instruction card: one sentence per move, always visible; "Show me why" / info icon opens the glossary tooltip; error feedback uses icon + text in non-red (amber/slate) and names the real-world reason (polarity, gauge, rating, port count).
- Pointer input: single abstraction for mouse + touch; all interactions reachable by tap; keyboard fallback for Start/Restart/Pause.
- Scenes: `Boot/Title`, `Workshop` (phase scenes), `Glossary` drawer, `Settings` (every option has inline explanation), `About/Legal`, `Results`.

## Phase 4 — Game layer: phases, deep modes, snow payoff

1. **First Light** (solar → wall): one panel, PV+/PV−, 2-port lever connector, first light appears and a small snow patch melts within the first 45 s.
2. **House Backup** (solar + battery + load): 3 panels in series → hybrid inverter → battery → AC load panel → heater; 5-port connector at the junction; teach one house.
3. **Microgrid**: hand-wire the backbone (house feeder, microgrid node, grid-tie/isolation point), then fast-forward the taught pattern across 3 houses per grid and 3 microgrids (27 panels) as a live animated simulation; snow coverage over houses/greenhouse melts with delivered power; finish all 3 microgrids within the time budget.
4. **Deep modes** (menu: "Deep Wiring"): Deep Solar Panel (panel leads, polarity, string to the next panel), Deep Heater (breaker, hot/neutral/ground, gauge vs load current, connector, ground path), Deep House (complete single-line: 3-panel string, DC isolator, inverter, battery, AC panel, grounding, load), Deep Microgrid (3 houses, per-house breaker/disconnect, feeder, PCC/grid-tie, islanding transfer). Each uses the same rules engine, more steps, and real diagnostic feedback.
5. **Stretch only if time remains:** practical-considerations tips (lever order, strip length check, strain relief, labelling, isolation procedure before working) and any extra deep content.

## Phase 5 — Polish / UX / UI (and audio when providers are named)

- Visual pass: winter palette, subtle snow/shimmer, clear wire colors and gauge thickness, large readable labels; ensure GL Compatibility on mobile.
- Copy pass: every instruction names the part generically and explains the "why"; no jargon without a tooltip; spell-checked (Codespell).
- Settings: text size, reduced motion, high-contrast wire labels, sound toggle, language placeholder, "explain every setting".
- Audio: **not implemented now**; leave `Sfx`/`Voice` buses and content keys; add SFX/voice prompts only after the user provides provider/model details.

## Testing ladder (mapped to the requested hierarchy)

1. **Unit** — xUnit `dotnet test` on `core/` (all electrical rules, tutorial steps, snow math). Run locally and in CI `test` job.
2. **CI/CD E2E** — headless Godot scenario run (`-- --e2e`) driving full playthroughs through real input events/scene tree, plus Web export job and a browser smoke (Playwright/Firefox in CI, offline after install). Every PR runs all of it.
3. **VLA interaction** — `tools/vla/` scripted runner: launches the game via Godot MCP (`run_project`), executes scenario JSON (wait, `game_screenshot`, click at normalized coords or node, `game_get_ui`/tree assertions, `game_get_errors`), saves screenshots + action/assert log under `artifacts/vla/` (gitignored). Covers each phase and each deep mode as they land. Model-driven VLA (vision model choosing actions) only if `OPENROUTER_API_KEY` is provided; non-blocking and documented.
4. **Human** — `docs/PLAYTEST.md` checklist: 45 s hook, 2 min comprehension, 4–10 min completion, phone-portrait touch and desktop mouse, no trademark strings visible, every term has a tooltip, all settings explained; results recorded in a GitHub issue.

## Uploads (manual itch.io)

- `v0.0.1-config`: draft page + zip from CI artifact.
- After Phase 3 main path: unlisted test build; one human playtest.
- After Phase 4: release candidate upload to the jam, verify it plays in browser on desktop and phone, check AI/pre-made-assets disclosure, then **Submit your project** on the jam page (user action) and freeze the build during voting.
- Use `gh release create` per checkpoint with the Web zip attached so every upload is versioned.

## Risks / cut order

- **C# Web export is the one architectural risk** — spike in Phase 0 step 3; GDScript fallback recorded in `DESIGN.md`.
- No export templates locally: download mono templates before any export work.
- `gh` commands require user approval and one interactive login; do this first.
- Jam clock: cut from the bottom — voice/SFX → extra practical tips → extra scenarios → polish extras → Deep Microgrid → Deep House. Never cut: playable Web build, 3-phase main path, snow melt, tooltips/instructions, submission.
- Accuracy liability: cite sources in `docs/RESEARCH.md`; game displays "training aid, not a substitute for local electrical code or a licensed electrician".
- Trademarks: grep the repo before upload for brand/product names (gitleaks/codespell won't catch these); keep a deny list in `DESIGN.md`.

## Out of scope now

Voice prompts, music/SFX, butler CI uploads, native desktop exports, model-driven VLA CI, localization (keep UI strings extraction-ready), post-jam deep content and extra microgrid topologies (listed in `ROADMAP.md`).
