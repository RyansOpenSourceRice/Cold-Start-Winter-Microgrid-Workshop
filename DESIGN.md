# Design: Cold Start: Winter Microgrid Workshop

This document records **why** the project is shaped the way it is. The behavioral contract lives in `SPECIFICATION.md`.

## Goals and constraints

- Built for Devs That Jam DTJ36 #33 (theme: Modern Simulation combined with Winter), submissions close 2026-12-27 23:00 UTC. The jam prefers browser builds and asks that AI use (and any pre-made assets, if used) be disclosed on the itch.io page and submission form; this project uses no pre-made assets.
- Duration target: fun and clear inside 2 minutes for a reviewer, minimum about 4 minutes, maximum 10 minutes for a full run.
- Audience: people who have never wired a solar microgrid; optional deep modes reward people who want actionable, practical detail.
- No trademarked product names. Connectors are "lever connectors" (2-port and 5-port), solar plugs are "PV cable couplers", and hardware is named generically.
- Every clickable target has a slow-blinking yellow outline; every move has a text instruction; every technical name has a tooltip and a glossary entry.

## Engine, language and repository layout

- **Godot 4.8 with GDScript, standard (non-mono) Godot build.** Godot is the maintenance preference for games and the Godot MCP server drives scene and project operations.
- **Language decision is forced by the browser requirement.** The first configuration spike tried the C#/mono route (the maintainer preference for structured code, .NET 10 SDK, `Godot.NET.Sdk/4.8.0`). Godot 4.8 stable mono refuses the export with: *"Exporting to Web is currently not supported in Godot 4 when using C#/.NET"*. The mono template archive also ships no web templates, and the standard export templates refuse the C# project. Since the jam prefers browser builds and mobile/desktop Web is the delivery target, the documented fallback was applied immediately: the game, UI and rules core are GDScript, built and exported with the standard Godot 4.8 binary. The mono editor can still run and test the project, but not export it. Do not reintroduce C# unless Godot ships C# Web export and the maintainer approves.
- **`game/core/` is engine-free plain GDScript.** The wiring model, electrical data tables, tutorial step logic and snow-melt math do not touch nodes, physics or rendering and are unit-tested headlessly (`godot --headless --path game --script res://tests/run_unit_tests.gd`). The jam's game itself is ephemeral; the core rules library is the piece worth keeping after the jam.
- **`game/` is the whole Godot project** (`project.godot`, scenes, scripts, autoloads, core, tests, export preset, icon). It sits in a subfolder so the repository root stays a clean document-and-config root and the Godot-specific files are not mixed with the owned-repository baseline.
- **Portrait 720 x 1280, GL Compatibility renderer, Web export without threads.** Mobile and desktop browsers are the target. A single-threaded Web build works on static hosting such as itch.io without cross-origin isolation headers. Native desktop export is not a jam requirement.
- **Determinism.** The simulation is a fixed-step state machine with no physics and no runtime randomness; visual animation (snowflakes, highlights) may use cosmetic randomness but never changes game state. This makes unit and browser E2E checks repeatable; VLA evaluation is a separate manual/model-driven action.

## Teaching model: teach one unit, replicate the rest

Wiring 27 panels by hand would not fit a 10-minute game, and wiring everything through one abstract "bus" would teach nothing real. The resolution:

- The main path hand-wires one representative unit at each level (one panel, one house, one grid backbone). Once the player demonstrates it, the game replays the demonstrated pattern across the remaining units as an animated simulation (3 houses per grid, 3 microgrids, 27 panels total) and the player watches the power flow and the snow melt.
- **No universal giant bus.** Every splice is a local connector with a port count and current rating, and DC positive, DC negative, AC line, AC neutral and protective earth stay on separate conductors and separate connector ports. The rules engine rejects mixing voltage classes, reversed polarity, overfilled ports and undersized conductors. The deep modes expose the full point-to-point topology for one panel, one heater, one house and one microgrid.
- **Deep modes** (deep solar panel, deep heater load, complete house backup, deep microgrid) reuse the same rules engine with more steps and real diagnostic feedback. They are the "actionable skills" track; extra field-practice tips are a stretch goal.
- **Power and data are separate layers.** Microgrids and deep microgrids add a low-voltage data layer (Ethernet/RJ45, RS-485/Modbus RTU and CAN) from the controller to the hybrid inverter, battery BMS, smart meter/PCC, House 1 relay or transfer switch. Data links carry measurements, battery limits and commands; they never carry load current, never land on lever connectors, and do not change power or snow math. The controller needs telemetry to know power and capacity limits before closing a grid tie or islanding.

## Electrical model (simple but defensible)

- The game models connectivity plus table-driven checks, not circuit simulation: conductor role and polarity, voltage class (PV DC, battery DC, AC), wire gauge versus current using an ampacity table with the 80 percent continuous-load rule, connector port count and current rating, breaker coordination, and series-string arithmetic (voltage adds, current stays the same). Power balance across photovoltaics, load, battery and grid determines snow melt.
- Values are chosen from public references (NEC 2023 Articles 690, 705, 250, 240 and 310, IEC equivalents, generic lever-connector datasheets) and recorded with sources in `docs/RESEARCH.md`. Each simplification is stated in the glossary so the game never pretends to be code.
- The game displays "training aid, not electrical code" in the About and Legal screen and the README.

## UI and accessibility

- Winter palette (deep navy, ice blue, snow white) with yellow reserved for the attention highlight. Red is reserved for "enemy" by the maintainer's gameplay-colour convention, so wiring errors use amber/slate with an icon and text instead of red.
- Errors name the real-world reason in plain language and link to the glossary term. Reduced motion replaces the blinking outline with a steady outline. High-contrast wire labels and larger text are settings, and every setting has an explanation next to it.
- Learning order: component placement is never a player step. The player only routes wires and operates connectors; the animation seats every conductor of a multi-port plug, while a wrapped cable routes as one object.

## Real-world look and feel (flat 2D hardware)

The board must not read as a bare schematic: an abstract diagram does not prepare anyone for real equipment. The art direction is a **blend of real hardware design with flat 2D simplicity**:

- Every device is drawn as a recognisable, generic version of the real thing, with the details an installer actually looks for: a PV panel has a cell matrix, aluminium frame, factory leads and inline PV cable couplers; a lever connector uses repository-generated SVG sprites with a charcoal polymer housing, translucent inspection cover, copper contact cages, wire-entry clamp ports, hinged amber levers with clamp feet, a test slot, and a printed port count, rating and strip length; an AC breaker is a DIN-rail module with printed rating, terminal screws and a toggle; a DC isolator has a rotary knob; grid-tie and transfer switches are enclosed switch-disconnectors with a large handle; the hybrid inverter has heatsink fins, a status display, LEDs and terminals; the battery has `+`/`-` posts and charge bars; the heater is a convector with fins and a coil; junction boxes have lids, screws and cable glands. Data components add labelled `ETH`, `RS-485` and `CAN` jacks and a telemetry monitor.
- Wires keep real colours and gauges. Always-on role tags (`PV+`, `PV-`, `L`, `N`, `PE`, `BAT+`, `BAT-`) and gauge captions (`2 x 10 AWG`) sit beside the conductors; the high-contrast setting enlarges them.
- Each level's intro card carries an **"In the real world"** note that ties the step to the physical part or practice (coupler keying, a house feeder landing on a 5-port connector, a 12 AWG wire capped by a 20 A breaker, an open PCC during an outage).
- Colours stay flat and limited to the winter palette (`docs/ART_DIRECTION.md`); no photoreal rendering, no brand shapes or logos.

## Playtest feedback (v0.2.0)

The first human playthrough drove five changes, all kept deterministic and inside the jam cut order:

- **Houses must read as on or off at a glance.** Off/connected/powered are a core predicate (`WorkshopState.house_status`) rather than a drawing afterthought. A house has a state pill, an interior/window light, a warm halo and a lit transom when power flows, snow stays on the roof, and `deep_microgrid` shows each breaker closing as `CONNECTED` before islanding lights the whole house `POWER ON`. Words, a dot and light are used together, never colour alone.
- **SI prefixes instead of 1000-watt units.** A pure `game/core/units.gd` formats player-facing power with a mantissa in `[1, 1000)` and no trailing zero decimals, so `1500 W` becomes `1.5 kW`, `3600 W` becomes `3.6 kW`, and rounding can never print `1000 W`. Numeric watt fields and data ids stay unchanged; a copy-guard test bans raw values in level text.
- **Only relevant features are active.** The board accepts input only on `WorkshopState.actionable_nodes()`, non-active nodes dim to half alpha, overlays expose only their own controls, the results modal hides the bottom bar/card and disables the board, and `Why?` hides when no term applies. The breaker-rating bug where tapping the breaker hid the rating buttons was fixed; tapping it now keeps the options unobstructed.
- **Camera and lazy construction instead of cramming the board.** `game/core/view_frame.gd` is pure framing math (fit content, frame active targets, clamp zoom 0.75-1.15, clamp offset); `BoardView` draws through the transform with clipping, screen-space 88 px hit targets, background pan, wheel zoom and a Recenter chip, and culls everything outside the visible rectangle. `Levels.by_id` constructs only the requested level; menus use lightweight metadata. Godot Web packs all scripts into one PCK, so "dynamic load" is construction and draw culling, not remote asset streaming.
- **Calm, secular winter-solstice audio with a real Sound toggle.** Three original instrumental tracks generated with Runware MiniMax Music 2.6 are edited to seamless 78 s loops and played in a fixed order with crossfades; seven short Replicate Stable Audio 2.5 cues cover every existing `Sfx.play` hook. No lyrics/vocals, no religious music, no pre-made samples. `Sfx` owns Music/SFX/Voice buses and pauses/mutes all audio when Settings -> Sound is off; voice prompts stay deferred.
- **Browser interaction E2E is CI; VLA evaluation is a separate action.** `tools/e2e/run_browser_e2e.mjs` is the browser-level runtime test in CI/CD E2E: it plays all seven levels plus the About & Legal modal and Settings audio toggle (98 distinct screenshots on v0.4.0), asserts units, house states, breaker-prompt sizing, Complete House Backup wording, data links/media/telemetry, wrong-breaker recovery, active-control gating, audio load/Sound-toggle behavior and all seven cue names through a read-only `?e2e=1` feed. VLA evaluation is not a CI gate: it is a separate manual or model-driven action that reviews the run's screenshots and instructions for WHY gaps (why a step is done, electrical/safety motivation, terminology) and WHAT gaps (what to do next, missing affordance/instruction/feedback), using `tools/vla/WHY_WHAT_PROMPT.md`. The recorded real-world emulation assessment (`docs/VLA_EMULATION_ASSESSMENT.md`) explains what the scripted browser run proves and what physical skill would still need; no physical or model-driven VLA policy was built or claimed.

## Change notes (v0.4.0)

- **Audio provenance and edit pipeline:** `tools/audio/generate_audio.py` calls Runware/Replicate, stages raw downloads outside the repo, encodes final assets, and records prompts/seeds/checksums in `tools/audio/audio_manifest.json`; keys come only from env vars. Music is OGG Vorbis under 1 MiB per track and SFX are mono WAV under 150 KB to satisfy the repository hygiene hook and Web download size. Timed cues are trimmed/faded; music loops use an equal-power tail/head crossfade.
- **Audio playback:** `Sfx` keeps a fixed playlist, two crossfading players and a three-player SFX pool, creating Music/SFX/Voice buses at startup. Settings -> Sound is the single mute control for music and SFX; voice remains a stub. Browser E2E verifies actual exported audio loading, pause/mute/resume and cue coverage.

## Change notes (v0.3.0)

- **Data layer placement:** adding the data band below the power board (`board_size` 720 x 970) avoided cramming Ethernet/RS-485/CAN ports into the existing replication layout. Camera framing, culling, pan/zoom and recenter already handle taller levels; the data monitor is decor and never dimmed or hit-tested.
- **Complete House Backup naming:** "Deep House" reads like a genre, not a task to a new player. Visible wording says "Complete House Backup" and "House backup complete"; the internal id `deep_house` stays stable for tests, links and history.
- **Breaker discoverability:** the 15/20/30 A buttons were present but small and easy to miss. A visible "Breaker rating" prompt and 88 px buttons make the choice explicit, while the 125% continuous-load and 12 AWG protection rules stay unchanged.
- **Lever realism:** generated SVG sprites (`tools/art/generate_hardware_assets.py`) give the lever connector a physical housing, translucent cover, metallic contact cages and hinged levers with clamp feet. Keeping the existing logical mouth/hinge geometry preserves animation, hit targets and E2E coordinates.

## Owned-repository baseline and deliberate deviations

The repository applies the full §29 baseline (root docs, pre-commit gate, Renovate, CI). Deviations and notes:

- **Root-directory budget exceeded.** The maintainer's baseline requires many root documents (`README`, `LICENSE`, `CHANGELOG`, `MAINTAINERS`, `GOVERNANCE`, `CITATION`, `ROADMAP`, `SECURITY`, `DESIGN`, `SPECIFICATION`, `AGENTS`, `THIRD_PARTY_NOTICES`, `.gitignore`, `.pre-commit-config.yaml`, `renovate.json`). The overflow is intentional and required by policy; supporting files live under `game/`, `tools/`, `docs/` and `.github/`.
- **No `corral.json`.** The Godot ecosystem descriptor is `game/project.godot`; the project has no package-manager descriptor of its own.
- **CI jobs not applicable, documented instead of dropped:** `container` (Trivy) - no container image is built; `dynamic` (Nyx) - the game is a static client with no server or privileged runtime to boot; `reliability` (Plumbline) - no LLM or agent code ships in the game (a scripted browser E2E runner and the Godot MCP are development-only); `proof` (GNATprove) - no SPARK or Ada code. `sast` runs OpenGrep.
- **Web export templates.** Web templates come from the standard `Godot_v4.8-stable_export_templates.tpz` archive, extracted to `~/.local/share/godot/export_templates/4.8.stable/`. The mono template archive contains no web templates. CI caches the extracted web templates.
- **Standard Godot binary for export.** The C#-capable mono editor refuses Web export even for a GDScript-only project, so CI and local export instructions use the standard `Godot_v4.8-stable_linux.x86_64` build. The mono editor can still run the project for development.
- **Trademark deny list.** Before every upload the repository is searched for product and brand strings (for example WAGO, MC4, SolarEdge, Enphase); generic names only.
- **Static hosting and Butler publishing.** The Web build is a static folder (HTML, JS, WASM, PCK, icons) pushed to itch.io with Butler from the `publish-itch` CI job on `main`, `v*` tags or manual dispatch, to channel `html5`, with `--userversion` from `game_info.gd` and `--if-changed`. The job runs only after pre-commit, unit/E2E, web export (smoke + browser interaction E2E) and SAST pass; it authenticates with repository secret `BUTLER_API_KEY` and target variable `ITCH_TARGET`. The first push creates the channel; marking it HTML5 / Playable in browser, setting project type HTML, uploading page images and submitting to the jam remain manual itch.io actions.

## History

- v0.1.0 (2026-12-27): initial configuration, title shell, glossary, CI, baseline docs. C# spike failed at Web export; switched to GDScript.
- v0.1.0 workshop slice (2026-12-27): rules core, seven levels, full workshop UI, real-world flat 2D hardware art, "In the real world" notes, browser interaction E2E scripted run (then labeled VLA) and research/art-direction docs.
- v0.2.0 (2026-12-27): playtest feedback: lit off/connected/powered houses, SI power formatting, only-active controls, camera framing/pan/zoom with culling and lazy level construction, full-game browser interaction E2E playthrough (then labeled VLA) with separate VLA real-world emulation assessment.
- v0.3.0 (2026-12-27): Complete House Backup naming, explicit breaker rating prompt and 88 px buttons, Ethernet/RS-485/CAN data layer with telemetry on Microgrid and Deep Microgrid, generated lever-connector hardware sprites, expanded browser E2E (97 screens) and unit tests (80).
- v0.3.1 (2026-12-27): About & Legal version/disclosure hotfix: version synced across project metadata and UI, legal copy states all gameplay assets are original and no pre-made assets are used, unit guards and browser E2E check the About & Legal modal (98 screens, 82 unit tests).
- v0.4.0 (2026-12-27): original instrumental music playlist + interface SFX generated with Runware MiniMax Music 2.6 and Replicate Stable Audio 2.5, audio catalog/autoload, Sound toggle mute/pause/resume, generator/prompts/manifest, audio unit guards and browser E2E checks (98 screens, 87 unit tests).
