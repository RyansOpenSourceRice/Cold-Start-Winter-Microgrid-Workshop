# AGENTS.md

Guidance for AI agents working in this repository. This is a validated subset of the maintainer's preferences (scope: projects owned by Ryan / RyansOpenSourceRice).

## Project facts

- Jam: Devs That Jam DTJ36 #33, theme Modern Simulation + Winter. Deadline 2026-12-27 23:00 UTC. Browser build first; AI use must be disclosed on itch.io and the jam form (this project uses no pre-made assets; say so if disclosure wording asks).
- Stack: **Godot 4.8, GDScript**. `game/` is the Godot project. `game/core/` is the engine-free rules code (plain scripts: electrical rules, tutorial steps, snow math). `game/tests/` holds the headless unit-test runner, test suites and E2E checks. `docs/` holds research, playtest and session history.
- **Language decision (forced):** Godot 4.8 refuses Web export for C#/.NET projects. Because browser playability is non-negotiable, the game and core are GDScript. Do not reintroduce C# unless Godot supports C# Web export and the maintainer approves the change. Use the standard (non-mono) Godot 4.8 build for unit tests and Web export; the mono build cannot export Web.
- Display title: **Cold Start: Winter Microgrid Workshop**. Repo and folder names are unchanged.
- Settings: 720 x 1280 portrait, `canvas_items` stretch, `keep` aspect, GL Compatibility, Web export without threads.
- No product or trademark names in the game or repo (no WAGO, MC4, SolarEdge, Enphase, etc.). Use generic names: lever connector (2-port / 5-port), PV cable coupler, hybrid inverter.
- The game is a training aid, not electrical code. Keep the disclaimer visible.

## Required commands

```sh
godot --headless --path game --import                                # fresh checkout: import generated SVG sprites and audio
godot --headless --path game --script res://tests/run_unit_tests.gd   # unit tests
godot --headless --path game -- --e2e                                # headless E2E smoke
godot --headless --path game --export-release "Web" build/web/index.html   # web export (standard Godot 4.8 build)
uvx pre-commit run --all-files                                       # lint, spelling, secrets, hygiene
```

Run the unit tests, the headless E2E, the Web export and pre-commit before claiming a change is done. Type or lint failures are not left for later.

## Agent behaviour

- **Godot MCP first.** Use the Godot MCP server for project settings, scene edits, script creation and runtime checks where it provides the operation. Do not hand-edit `.tscn` or resource IDs the MCP can generate correctly.
- **E2E is a standing rule.** Every feature ships with an automated end-to-end check under `game/tests/` or `tests/` wherever practical; unit-only coverage needs a stated reason in `DESIGN.md`. Keep the testing ladder intact: unit, CI E2E (headless + browser interaction), VLA evaluation (a separate action for WHY/WHAT gaps, not a CI gate), human playtest.
- **VLA evaluation is separate from CI/CD E2E.** CI E2E checks functional runtime behavior ("does it work"). VLA evaluation is a separate manual or model-driven action that checks WHY/WHAT comprehension, instruction and conceptual gaps ("why does this step exist and what does it ask"). Do not gate CI or publishing on VLA evaluation, and do not label the scripted Playwright browser E2E runner (`tools/e2e/run_browser_e2e.mjs`) as a VLA.
- **TDD for the core.** Electrical rules and tutorial steps are written as failing tests in `game/tests/` first, then implemented in `game/core/`.
- **Deterministic simulation.** No engine physics, no time-of-day or random inputs in game state; fixed-step math only. Cosmetic animation may use randomness.
- **Power vs data.** Data cables (Ethernet/RJ45, RS-485/Modbus, CAN) carry measurements, limits and commands only; they are not power conductors, never land on lever connectors and use `game/core/data_layer.gd`. Generated hardware sprites come from `tools/art/generate_hardware_assets.py`; commit the generator with outputs.
- **Generated audio.** Music and SFX come from `tools/audio/generate_audio.py` (Runware MiniMax Music 2.6, Replicate Stable Audio 2.5); commit the generator, `prompts.json`, `audio_manifest.json` and final OGG/WAV plus `.import` files. Keys only from `RUNWARE_API_KEY`/`REPLICATE_API_TOKEN` env vars; never write them into files, docs or logs. Music is instrumental secular winter-solstice (no lyrics/vocals/religious motifs); no pre-made audio. Voice prompts remain deferred.
- **Sub-agents.** Use sub-agents for independent research and for parallel work in separate directories (`game/core/`, `game/scripts/`, `docs/`); do not let two writers touch the same file.
- **No secrets.** Never write tokens, PATs, API keys or `.env` content into repository files, docs, plans or logs. The global Kilo config contains live keys; never copy it.
- **Docs stay current.** Update `CHANGELOG.md`, `DESIGN.md`, `SPECIFICATION.md`, `ROADMAP.md` and `docs/SESSION_LOG.md` as part of the change; never retroactively.
- **Jam cut order.** Cut from the bottom: voice and SFX, extra practical tips, extra scenarios, polish extras, deep microgrid, complete house backup (`deep_house`). Never cut: playable Web build, 3-phase main path, snow melt, tooltips and instructions, submission.
- **Uploads.** CI publishes the Web build to itch.io with Butler (`publish-itch` job, channel `html5`, version from `game_info.gd`) after the four CI jobs pass on `main`, `v*` tags or manual dispatch, using repository secret `BUTLER_API_KEY` and variable `ITCH_TARGET`. After the first push the HTML5 / Playable in browser tag and HTML project type are set in itch.io; store page images, disclosure and the jam submission remain manual. Never claim a deployment or submission happened unless it did.

## Content and UX rules

- Slow-blinking yellow outline (about 2 second period, soothing, no strobing) around the next clickable target; steady outline when reduced motion is on.
- Every move has a text instruction; every technical name has a tooltip and a glossary entry.
- Placeholder text is never hidden or guessed at: if a value is unknown, say so and verify it. Electrical values are sourced in `docs/RESEARCH.md`.
- Red is reserved for "enemy" in gameplay surfaces; errors use amber or slate with an icon and text.
- Never simulate component placement as a player step. Route cables as one wire; seat every conductor one at a time at a controller or lever connector.
- 45 second hook, 2 minute comprehension, 4 to 10 minute completion. Every menu setting has an inline explanation.
- Fonts when added: Overpass for interface text, Atkinson Hyperlegible as an accessibility option (SIL OFL, license text bundled).

## Git and identity

- Commit author: `RyansOpenSourceRice` with the GitHub noreply address; first name only in shared artifacts. Full name and contact email appear only in `CITATION.cff`.
- Branch work and open a pull request against `main`; keep CI green. Do not commit, amend, push or merge unless the task calls for it.
- Commit messages: concise, imperative, conventional where useful (for example `feat(game): add lever connector seating animation`).
