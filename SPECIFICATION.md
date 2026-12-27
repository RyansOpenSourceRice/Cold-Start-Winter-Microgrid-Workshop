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
| Version | `game/core/game_info.gd` `VERSION`, shown on the title screen (`v0.1.0`) |

The game stores no personal data and makes no network calls at runtime. Settings are in memory for the session (persistent storage may be added without changing the contract below).

## Title screen and shell (v0.1.x)

- Shows the title "Cold Start: Winter Microgrid Workshop", tagline, version and the disclaimer "training aid, not electrical code".
- **Start the Workshop** starts the three-phase main path at First Light. **Deep Wiring** opens the menu for the four deep modes. **Settings** and **About & Legal** open their panels.
- Each level opens with an intro card: phase label, title, goal, a boxed **"In the real world"** note, a short how-to-play hint and **Start wiring**. While wiring, the card shows the current instruction, the next target and options for `Why?` / `Continue` as applicable.
- On completion, a results modal shows the level summary, power, snow melted, time and the next action.
- **Settings** contains four options, each with an inline explanation:
  - `Reduced motion` - stops the yellow highlight blinking and shortens wire animations.
  - `Sound` - enables interface sounds, music and voice (default on).
  - `High-contrast wire labels` - adds large `PV+`, `PV-`, `L`, `N`, `PE` tags beside wire ends.
  - `Larger text (115%)` - scales interface text.
- **About & Legal** shows the project description, version, Apache-2.0 license, AI disclosure, "training aid" disclaimer and open-source component notice.

## Glossary contract

- Every technical name displayed in the game resolves to a glossary entry `{term, definition, why}` in `Glossary` (autoload) and is shown in a tooltip or the glossary drawer. Lookup is case-insensitive.
- Entries in v0.1.x (27): PV, solar panel, microgrid, lever connector, port, conductor, AWG, polarity, series wiring, inverter, hybrid inverter, battery, load, heater, breaker, PV string, utility grid, point of common coupling, islanding, grounding and bonding, PV cable coupler, DC isolator, transfer switch, continuous load, ampacity, junction box and strip length. `docs/RESEARCH.md` lists further terms for later expansion.

## Interaction contract

- Clickable and tappable targets have a minimum size of 88 x 88 viewport pixels (portrait 720 wide).
- The next expected target is outlined with a slow-blinking yellow rounded highlight (about 2 second period, smooth fade, no strobing). With `Reduced motion` on, the outline is steady.
- A text instruction card is always visible and states the next move in one sentence.
- Wrong actions never end the run silently: the game explains the physical reason (for example reversed polarity, AC wire in a DC connector, wire gauge too small for the current, too many conductors in one port) and names the glossary term.
- Component placement is never a player step.
- Routing a wrapped or lashed cable is a single drag of one cable object. Connecting a cable or 2-port or 5-port wire group to a lever connector animates every conductor of that group seating one by one, in order, followed by the lever closing. `skip` (Enter) or a tap completes the animation immediately.
- Lever connector state: `open` (accepts conductors, does not conduct) and `closed` (clamps and conducts).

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
| 3. Microgrid | House feeder, microgrid node, point of common coupling and grid-tie disconnect; then the taught pattern replicates across 3 houses per grid and 3 microgrids (27 panels) | Animated replication and grid power flow; snow across all three microgrids melts |

## Deep modes

- **Deep solar panel:** panel leads and polarity, stringing one panel to the next (PV+ to PV-, PV- to PV+ as the string requires), connector port and rating check.
- **Deep heater load:** breaker, line, neutral, protective earth, wire gauge versus continuous heater current, lever connector, ground path.
- **Deep house:** complete single-line from three panels in series through DC isolator and hybrid inverter to battery, AC panel, grounding and heater load.
- **Deep microgrid:** three houses with per-house breaker or disconnect, feeder, grid-tie point and explicit islanding transfer.

Each deep mode uses the same rules engine and ends in an explanatory summary.

## Testing contract

1. **Unit (`godot --headless --path game --script res://tests/run_unit_tests.gd`):** every rule above, both valid and invalid wiring; connector port count; series math; snow-melt arithmetic; tutorial step validation; glossary completeness for names used in data tables.
2. **CI/CD E2E (`godot --headless --path game -- --e2e`):** drives the title screen and each phase through synthetic input and asserts state. CI also exports the Web build with the standard Godot 4.8 build and uploads the artifact.
3. **VLA interaction (`tools/vla/run_vla.mjs`):** scripted browser run against the exported Web build (headless Chromium, 720 x 1280 viewport). It taps through First Light from the title to the results screen, screenshots every action into `artifacts/vla/` with `vla-summary.json`, and fails on page errors, wrong canvas size or fewer than six distinct screens. CI runs it in the `web-export` job. An optional model-driven VLA run stays gated on a CI secret.
4. **Human interaction (`docs/PLAYTEST.md`):** checklist for the 45 second hook, 2 minute comprehension, 4 to 10 minute completion, phone and desktop pointer input, tooltip coverage and trademark-free text.

## Version compatibility

- Version 0.1.x covers the title shell, workshop, seven levels and game layer in the same project layout. Data tables are versioned by the `version` field in `game/core/data/*.json`.
