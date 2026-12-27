# Specification: Cold Start: Winter Microgrid Workshop

This document describes **what** the game does: its states, rules, inputs and outputs. The rationale is in `DESIGN.md`.

## Runtime contract

| Item | Value |
| --- | --- |
| Engine | Godot 4.8 stable, GDScript (standard non-mono build for tests and Web export) |
| Viewport | 720 x 1280 portrait, stretch `canvas_items`, aspect `keep` |
| Renderer | GL Compatibility (desktop and mobile) |
| Targets | Mobile Web and Desktop Web (single-threaded Web build), native desktop for development |
| Autoloads | `AppState` (`autoload/AppState.gd`), `Settings` (`autoload/GameSettings.gd`), `Glossary`, `Sfx` |
| Input actions | `interact` (Space), `cancel` (Escape), `restart` (R), `skip` (Enter); pointer = mouse or touch |
| Version | `game/core/game_info.gd` `VERSION`, shown on the title screen and in About & Legal (`v0.4.0`) |

The game stores no personal data and makes no network calls at runtime. Settings are in memory for the session (persistent storage may be added without changing the contract below).

## Title screen and shell (v0.4.x)

- Shows the title "Cold Start: Winter Microgrid Workshop", tagline, version and the disclaimer "training aid, not electrical code".
- **Start the Workshop** starts the three-phase main path at First Light. **Deep Wiring** opens the menu for the four deep modes. **Settings** and **About & Legal** open their panels.
- Each level opens with an intro card: phase label, title, goal, a boxed **"In the real world"** note, a short how-to-play hint and **Start wiring**. While wiring, the card shows the current instruction, the next target and options for `Why?` / `Continue` as applicable.
- On completion, a results modal shows the level summary, power, snow melted, time and the next action.
- **Settings** contains four options, each with an inline explanation:
  - `Reduced motion` - stops the yellow highlight blinking and shortens wire animations.
  - `Sound` - turns interface sound effects and background music on or off (default on); voice prompts are not included. Turning it off mutes the Music/SFX/Voice buses, pauses music and stops active SFX; turning it on resumes music and cue playback.
  - `High-contrast wire labels` - adds large `PV+`, `PV-`, `L`, `N`, `PE` tags beside wire ends.
  - `Larger text (115%)` - scales interface text.
- **About & Legal** shows the project description, version (`GameInfo.VERSION`), Apache-2.0 license, AI disclosure stating all gameplay assets are original, no pre-made assets are used, and AI-generated code, copy, vector art, music and sound effects are disclosed on itch.io, "training aid" disclaimer and open-source component notice.

## Audio contract (v0.4.0)

- `Sfx` (autoload) owns buses `Music` (-14 dB), `SFX` (-6 dB) and `Voice` (-6 dB, unused until voice prompts exist), with Master as send.
- Three original instrumental tracks live in `game/assets/audio/music/*.ogg`: `first_light_frost`, `longest_night_workshop`, `returning_sun`. They are fixed-order playlist entries (`audio_catalog.gd`), each processed as a seamless 78 s loop, with a 1.2 s crossfade between tracks. Music starts from the title screen and continues across title/workshop/results. No lyrics, vocals or religious music.
- Seven interface cues live in `game/assets/audio/sfx/*.wav` and map to existing `Sfx.play(...)` calls: `ui_open`, `ui_toggle`, `ui_start`, `ui_pick`, `ui_ok`, `ui_error`, `ui_complete`. `ui_error` is a soft muted double-thud, not a harsh buzzer. Cues may overlap on a three-player pool.
- `Settings.sound_enabled` (default true) gates all audio: when false, bus mute + music pause + active SFX stop; `Sfx.last_cue` still records the requested cue but `cue_play_count`/`played_cues` do not increment.
- `Sfx.debug_snapshot()` exposes read-only audio state (`music_tracks`, `sfx_cues`, `music_track`, `music_playing`, `music_muted`, `sfx_muted`, `last_cue`, `cue_play_count`, `played_cues`) for E2E. `voice(key)` remains a no-op stub.
- All audio assets are AI-generated for this project (Runware MiniMax Music 2.6 / Replicate Stable Audio 2.5); provenance is in `tools/audio/audio_manifest.json` and `THIRD_PARTY_NOTICES.md`.

## Glossary contract

- Every technical name displayed in the game resolves to a glossary entry `{term, definition, why}` in `Glossary` (autoload) and is shown in a tooltip or the glossary drawer. Lookup is case-insensitive.
- Entries in v0.3.x (35): PV, solar panel, microgrid, lever connector, port, conductor, AWG, polarity, series wiring, inverter, hybrid inverter, battery, load, heater, breaker, PV string, utility grid, point of common coupling, islanding, grounding and bonding, PV cable coupler, DC isolator, transfer switch, continuous load, ampacity, junction box, strip length, data link, Ethernet (RJ45), RS-485 (Modbus RTU), CAN bus, telemetry, microgrid controller, smart meter and battery management system (BMS). `docs/RESEARCH.md` lists further terms for later expansion.

## Interaction contract

- Clickable and tappable targets have a minimum size of 88 x 88 screen pixels (portrait 720 wide), including after camera zoom (`88 / zoom` in board space).
- **Only relevant features are active.** The board accepts input only on the current step's actionable nodes (`WorkshopState.actionable_nodes()`): both ends for a cable route, the named connector, the connector group, the switch or the breaker. Non-active nodes are dimmed to half alpha and ignore taps; once a level is complete the board accepts no input. Intro, pause, why and results overlays expose only their own buttons; the bottom bar and instruction card hide behind results modals; `Why?` hides when no term applies; breaker buttons appear only on breaker steps.
- **Camera.** The board is drawn through a camera transform (`game/core/view_frame.gd`, zoom range 0.75 to 1.15). `microgrid` and `deep_microgrid` declare `board_size: [720, 970]` so a data band sits below the power layout; other levels use 720 x 760. Each step frames the union of active target rectangles plus padding, clamped to the board; completion frames the whole board. Dragging empty board background pans when content overflows the view; the mouse wheel zooms on desktop; a `Recenter` chip appears only after a manual pan. Camera moves tween smoothly and become instant with `Reduced motion`. The board clips its drawing to its viewport rectangle.
- The next expected target is outlined with a slow-blinking yellow rounded highlight (about 2 second period, smooth fade, no strobing). With `Reduced motion` on, the outline is steady.
- A text instruction card is always visible and states the next move in one sentence. On a breaker step the card shows a `Breaker rating - choose one:` prompt and three 140 x 88 px rating buttons from the moment the step starts; tapping the breaker keeps the buttons visible and a wrong choice hides them until the breaker is tapped again. Other breaker copy stays within two lines at 115% text.
- Route steps for data cables highlight their source and target components just like power cables. Data cables draw as thin tagged links (`ETH`, `RS-485`, `CAN`), not as power bundles; the data monitor shows offline/online status and telemetry once all four links are routed.
- Wrong active actions never end the run silently: the game explains the physical reason (for example reversed polarity, AC wire in a DC connector, wire gauge too small for the current, too many conductors in one port) and names the glossary term. Non-active taps are ignored without an error.
- Component placement is never a player step.
- Routing a wrapped or lashed cable is a single drag of one cable object (tap-tap is also accepted). Connecting a cable or 2-port or 5-port wire group to a lever connector animates every conductor of that group seating one by one, in order, followed by the lever closing. `skip` (Enter) or a tap completes the animation immediately.
- Lever connector state: `open` (accepts conductors, does not conduct) and `closed` (clamps and conducts).

## Units and display contract

- Player-facing quantities use SI prefixes through `game/core/units.gd`: mantissa in `[1, 1000)`, up to 2 decimals, trailing zeros and dot trimmed, no thousands separators, rounding that would yield `1000 W` carries to `1 kW`.
- Examples: `0 W`, `12 W`, `400 W`, `1 kW` (1000 W), `1.2 kW` (1200 W), `1.5 kW` (1500 W), `3.6 kW` (3600 W), `9 kW`, `1 MW`. Power is shown this way in the HUD, results modal, level labels/intros/done text and player-facing data names. Raw `1500 W`, `3600 W` and `1000 W` are forbidden in player copy; numeric watt fields and ids such as `heater_1500w` stay numeric/unchanged.
- Voltage and current stay in V and A (for example `120 V`, `12.5 A`); `Units.format_si` supports other units if needed later.

## House power-state contract

- Every node with `subtype == "house"` has `WorkshopState.house_status(id)`: `"off"`, `"connected"` or `"powered"`; non-house nodes return `""`.
- `deep_microgrid` houses carry a `house_breaker` (`h1 -> br_h1`, `h2 -> br_h2`, `h3 -> br_h3`). Closing a house breaker changes that house to `"connected"`; the microgrid bus is not live until the transfer switch closes (completion), when all three become `"powered"`. In `microgrid`, houses `h1..h9` stay `"off"` until completion, then all are `"powered"`.
- Rendering is unambiguous with text, glyph and light, not colour alone: `off` is a cool slate house with dark windows and a `NO POWER` badge; `connected` keeps dark windows and shows an amber pilot dot with a `CONNECTED` badge; `powered` shows a warm amber interior, bright yellow (`#f7c948`) mullioned windows with a halo, a lit door transom and a yellow `POWER ON` badge. Snow stays capped on the roof. Reduced motion has no flicker.

## Loading and relevance budget

- `Levels.by_id(id)` builds only the requested level dictionary; `Levels.ids(difficulty)` and `Levels.meta(id)` give menus and results lightweight titles/subtitles/phase labels without constructing levels.
- The workshop node is created on first level launch; modals rebuild only on open; the board culls nodes, wires, snow zones and pre-wired hints outside the camera's visible rectangle grown by a margin. (Godot Web packs all scripts in the PCK; dynamic level/UI construction and draw culling are the load strategy.)

## Electrical rules contract (core)

Terminals are typed. A conductor has a role and belongs to exactly one voltage class:

| Class | Roles | Typical colours | Typical gauge |
| --- | --- | --- | --- |
| PV DC | `PV+`, `PV-` | red, black | 10 AWG PV wire |
| Battery DC | `BAT+`, `BAT-` | red, black | per battery current (research table) |
| AC | `L` (line), `N` (neutral), `PE` (protective earth) | black or red, white or grey, green or bare copper | 12 or 14 AWG branch, per load current |

Rules enforced by `game/core/` and covered by unit tests:

1. A connector only accepts conductors of one voltage class. AC and DC may not share a connector.
2. DC polarity must match (`+` to `+`, `-` to `-`). Reversed polarity is rejected with a polarity explanation.
3. A connector port accepts exactly one conductor. A 2-port connector holds at most 2 conductors; a 5-port connector holds at most 5 conductors.
4. Total current through a connector must not exceed its current rating (consolidated current rule for multi-port splices; exact value from the research data table).
5. A conductor's ampacity at its gauge, after the 80 percent continuous-load rule where it applies, must be at least the circuit current; the breaker rating must protect the smallest conductor in the circuit and not exceed the connector rating.
6. Panels in series: voltages add, current is the same as one panel. A three-panel house string uses three identical panels.
7. A circuit conducts only when every connector on the path is closed and every step's checks pass. An open lever, missing PE or open breaker means no current.
8. Grid-tied operation requires the point of common coupling closed and the grid present. When the utility grid is absent, the transfer to islanded mode must be explicit; accidental energizing of the grid connection is a fault.
9. Values (panel Vmp/Imp, heater watts, breaker ratings, connector ratings, ampacity table) live in data tables under `game/core/data/` with a source note; code never hard-codes a number that the table owns.

## Data-layer contract

- `game/core/data/comms.json` defines three low-voltage media: `ethernet` (RJ45, tag `ETH`), `rs485` (Modbus RTU, tag `RS-485`) and `can` (tag `CAN`); every media has `carries_power: false` and a glossary definition/why.
- `microgrid` and `deep_microgrid` each have four data cables and four route steps: controller -> inverter (Ethernet), inverter -> battery BMS (CAN), inverter -> PCC smart meter (RS-485), and controller -> House 1 relay (microgrid) or controller -> transfer switch (deep_microgrid) (Ethernet). Data cables have no `conductors`, gauge, ampacity or lever seats and never alter `power_w`, snow melt or electrical checks.
- `WorkshopState.route_to` validates data cables through `game/core/data_layer.gd`: target must be a node with a matching `data_ports` jack, one cable per jack, media must match, and lever connectors or power-only nodes are rejected with a `data_not_power`/`wrong_data_media`/`data_port_full` explanation; invalid routes do not advance the step.
- `WorkshopState.data_links()`, `data_links_complete()` and `telemetry_text()` expose active links and representative telemetry. The board data monitor reads `Data offline` until all links are routed, then `Data online` with the level's power/capacity/frequency line; the results modal adds `Data: <telemetry>` when present.
- Data ports are drawn as tagged pills on controller (Ethernet x2), inverter (Ethernet, RS-485, CAN), battery BMS (CAN), PCC (RS-485), House 1 relay (Ethernet) and transfer switch (Ethernet). `data_monitor` is non-interactive decor and is not dimmed or hit-tested.

## Snow-melt contract

- Delivered power from correct, closed circuits accumulates as heat per snow zone in fixed simulation steps (deterministic, no physics engine).
- A snow zone with cover above zero shrinks in proportion to heat delivered; at zero cover the zone is thawed.
- Incorrect or incomplete wiring delivers no power and the simulation reports the fault instead of silently stalling.
- Win: all zones thawed within the time budget. The main path targets 4 to 10 minutes total; a reviewer should see the first light and first melted snow within 45 seconds.

## Phases (main path)

| Phase | Player wiring | Simulation after success |
| --- | --- | --- |
| 1. First Light | Panel `PV+`/`PV-` leads into a 2-port lever connector to the wall circuit; polarity check | Small snow patch melts; first light on |
| 2. House Backup | 3 panels in series, DC isolator, hybrid inverter, battery, AC load panel, heater load | House backup runs; snow over the house melts |
| 3. Microgrid | House feeder, microgrid node, point of common coupling and grid-tie disconnect; Ethernet/RS-485/CAN data links from controller, inverter, battery BMS, smart meter and House 1 relay; then the taught pattern replicates across 3 houses per grid and 3 microgrids (27 panels) | Animated replication and grid power flow; data monitor reports telemetry; snow across all three microgrids melts |

## Deep modes

- **Deep solar panel:** panel leads and polarity, stringing one panel to the next (PV+ to PV-, PV- to PV+ as the string requires), connector port and rating check.
- **Deep heater load:** breaker rating prompt/buttons, line, neutral, protective earth, wire gauge versus continuous heater current, lever connector, ground path.
- **Complete House Backup** (internal id `deep_house`): complete single-line from three panels in series through DC isolator and hybrid inverter to battery, AC panel, grounding and heater load.
- **Deep Microgrid:** three houses with per-house breaker or disconnect, feeder, grid-tie point, Ethernet/RS-485/CAN data links to controller/inverter/battery/PCC/transfer switch and explicit islanding transfer.

Each deep mode uses the same rules engine and ends in an explanatory summary.

## Testing contract

1. **Unit (`godot --headless --path game --script res://tests/run_unit_tests.gd`):** every rule above, both valid and invalid wiring; connector port count; series math; snow-melt arithmetic; tutorial step validation; glossary completeness for names used in data tables; audio catalog/file/cue/manifest guards (87 tests in v0.4.0).
2. **CI/CD E2E (`godot --headless --path game -- --e2e`):** drives the title screen and each phase through synthetic input and asserts state, including 3 loaded music tracks and 7 SFX cues. CI also exports the Web build with the standard Godot 4.8 build and uploads the artifact. After all four CI jobs pass on `main`, a `v*` tag or manual dispatch, the `publish-itch` job downloads `cold-start-web` and runs `butler push build/web "${ITCH_TARGET}:html5" --userversion <game_info.VERSION> --if-changed` with repository secret `BUTLER_API_KEY`; failure of any prerequisite blocks publication.
3. **Browser interaction E2E (`tools/e2e/run_browser_e2e.mjs`):** functional runtime browser run against the exported Web build (headless Chromium, 720 x 1280 viewport, URL `?e2e=1`). It plays the whole game: First Light, House Backup, Microgrid, then all four Deep Wiring levels, including one real drag route, a background pan + mouse-wheel zoom + Recenter camera check, a wrong 15 A breaker rejection before 20 A, all snow thaws, results screens and only-active-control checks. It also opens About & Legal and Settings, verifies `Version 0.4.0`, the no-pre-made-assets/AI-audio disclosure, 3 music tracks, 7 cues, music playing, Sound off muting/pausing and suppressing cues, Sound on resuming, and that all seven cues play during the full game. It screenshots every action into `artifacts/browser-e2e/` with `browser-e2e-summary.json`, and fails on page/console errors, wrong canvas size, missing levels, wrong SI power text, wrong house statuses, unrelated active buttons, off-target clicks having an effect, audio failures, or fewer than 25 distinct screens. The read-only state feed is documented in `tools/e2e/README.md`. CI runs it in the `web-export` job as part of CI/CD E2E.
4. **VLA evaluation (separate action, not CI):** a manual or model-driven evaluation that reviews the build, action screenshots and `browser-e2e-summary.json` for WHY gaps (why a step exists electrically/safety-wise, terminology, motivation) and WHAT gaps (what to do next, missing instruction/affordance/feedback). Prompts are `tools/vla/WHY_WHAT_PROMPT.md` and `tools/vla/REAL_WORLD_PROMPT.md`; the recorded real-world assessment is `docs/VLA_EMULATION_ASSESSMENT.md`. It is not a CI job, not a merge gate and adds no CI credentials; findings are teaching/UX follow-ups, separate from functional runtime failures.
5. **Human interaction (`docs/PLAYTEST.md`):** checklist for the 45 second hook, 2 minute comprehension, 4 to 10 minute completion, camera/relevance gating, house states, SI units, phone and desktop pointer input, tooltip coverage, trademark-free text and audio listening (calm loop, distinct cues, Sound toggle).

## Version compatibility

- Version 0.3.x covers the title shell, workshop, seven levels, SI units, active-target relevance gating, board camera, lit house states, breaker rating prompt, Complete House Backup wording, Ethernet/RS-485/CAN data layer, generated lever sprites and full-game browser interaction E2E in the same project layout. Version 0.3.1 was the About & Legal version/disclosure hotfix. Version 0.4.0 adds the three-track instrumental winter-solstice playlist, seven interface SFX, Sound toggle mute/pause/resume and audio E2E/unit guards. Data tables are versioned by the `version` field in `game/core/data/*.json` (electrical and comms both `0.4.0`).
