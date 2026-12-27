# Plan: Complete House wording, data layer, lever hardware art, and breaker UX

## Goal

Make four player-facing changes without breaking the existing CI/CD browser E2E or
mixing in VLA evaluation as a CI gate:

1. Make the breaker rating selector in Deep Wiring - One AC Load explicit, large and
   tested end to end.
2. Replace all visible `Deep House` wording with `Complete House Backup` while keeping
   the internal level id `deep_house` stable.
3. Add a separate Ethernet + CAN/RS-485 data layer to the main `microgrid` and
   `deep_microgrid` levels, teaching that power wires carry current while data links
   carry measurements, capacity limits and commands.
4. Replace the code-drawn lever connector look with generated, realistic lever-connector
   hardware sprites (source generator committed in the repo).

## Current findings and decisions

- **Breaker rating:** `deep_heater` currently shows `15 A / 20 A / 30 A` buttons in the
  instruction card from the start (and again when tapping the highlighted AC breaker).
  It is implemented in `game/core/levels.gd` (`deep_heater`, `deep_house`) and
  `game/scripts/workshop.gd` (`_breaker_row`, `_show_breaker_options`). Existing
  `tools/e2e/run_browser_e2e.mjs` and `test_breaker_choice_explains_wrong_sizes` already
  cover the 15 A rejection / 30 A rejection / 20 A acceptance flow. The buttons are only
  44 px tall and are easy to miss; fix the UX rather than changing the rule.
- **Wording:** visible title is `Deep House` and done text is `Deep house complete`.
  Use `Complete House Backup`, phase label `DEEP WIRING - COMPLETE HOUSE BACKUP`, and
  done text `House backup complete: ...`. Do not rename the level id `deep_house`.
- **Data layer scope (user decision):** add data steps to both `microgrid` (main) and
  `deep_microgrid` (deep). Use two visible media classes, with the realistic split:
  - **Ethernet (RJ45)** for controller/gateway/inverter/transfer-relay links.
  - **RS-485 (Modbus RTU)** for inverter-to-smart-meter links.
  - **CAN** for inverter-to-battery-BMS links.
  Explain in the glossary that data cables carry low-voltage measurements, limits and
  commands, never AC/DC load power. Ethernet/PoE is not a household power circuit.
- **Lever art:** the lever connector is currently code-drawn in
  `game/scripts/board_view.gd` (`_draw_connector`), not an image. Replace the simple
  rectangle/tab look with repository-generated SVG hardware sprites while retaining
  exact port/lever geometry, hit rects, seating animation, labels and ratings.
- **VLA boundary:** CI/CD E2E remains the functional runtime check. VLA evaluation is a
  separate manual/model-driven WHY/WHAT review and is not a merge or publishing gate.
  Do not add VLA API keys or a CI VLA job.

## Data-layer design

### Topology (same four links in both levels)

New data-band nodes in `microgrid` and `deep_microgrid`:

| Node id | Label | Data ports |
| --- | --- | --- |
| `controller` | Microgrid controller | Ethernet x2 |
| `inverter` | Hybrid inverter | Ethernet x1, RS-485 x1, CAN x1 |
| `battery` | Battery BMS | CAN x1 |
| existing `pcc` | Grid tie / smart meter | RS-485 x1 added |
| existing `h1` (main) | House 1 smart relay | Ethernet x1 added |
| existing `transfer` (deep) | Transfer switch | Ethernet x1 added |

Four route steps, inserted after the tie/splice connections and before the final
grid/islanding switch steps:

1. `controller -> inverter`: Ethernet (status, setpoints, capacity limits).
2. `inverter -> battery`: CAN (SoC, charge/discharge current limits, temperature,
   contactor state).
3. `inverter -> pcc`: RS-485/Modbus RTU (grid power, voltage, frequency).
4. `controller -> h1` (main) or `controller -> transfer` (deep): Ethernet (house load
   relay command, or islanding/transfer command).

Each route highlights its source and target nodes; no lever connector is used for data.
Data routes must never be accepted on power terminals or lever connectors.

### Board layout and telemetry

- Add `board_size: [720, 970]` to `microgrid` and `deep_microgrid`.
- Place the data band below the existing power layout (existing snow zones end at y ~686):
  - `controller` about `(20, 700, 170, 110)`
  - `inverter` about `(230, 700, 190, 110)`
  - `battery` about `(460, 700, 170, 110)`
  - `data_monitor` about `(20, 830, 680, 110)`, non-interactive decor.
- Add a small data-band caption (`DATA LAYER - low-voltage signals, not power`) and a
  data monitor panel. Before all links are routed show `Data offline`; afterward show
  representative telemetry:
  - Main microgrid: `PV 3.6 kW · Load 3 x 1.5 kW · Grid export 3.6 kW · Battery 78% ·
    50 A charge limit · 60.0 Hz`
  - Deep microgrid: `PV 3.6 kW · Load 3 x 1.5 kW · Grid 0 W (outage) · Battery 82% ·
    50 A charge limit · Islanded 60.0 Hz`
- Put the same telemetry line in the results modal as `Data: <text>` when a level has
  data links. Use existing SI formatting (`Units.format_power`); no raw `1500 W` copy.

### Core implementation (TDD first)

1. Add failing tests under `game/tests/` before core changes:
   - new `test_data_layer.gd` (or additions to `test_workshop_state.gd`):
     - valid Ethernet/RS-485/CAN routes succeed and advance the step;
     - routing a data cable to a power node/lever connector is rejected with a clear
       message and does not advance;
     - wrong media/port is rejected (Ethernet cable to CAN/RS-485 port, etc.);
     - one cable per data port; port capacity enforced;
     - data links never change `power_w`, ampacity checks or connector seating;
     - `microgrid` and `deep_microgrid` each finish with 4 data links covering all three
       media and a non-empty telemetry string;
     - all existing levels still solve, thaw and keep power behavior;
     - test comms table contains no power-carrying media.
   - add a copy guard test that no player-visible level/metadata text contains
     `deep house` (case-insensitive).
2. Add `game/core/data/comms.json` with media metadata (`ethernet`, `rs485`, `can`):
   id, display name, cable tag (`ETH`, `RS-485`, `CAN`), connector type, color, and
   `carries_power: false`. Extend `game/core/data.gd` to load it (or add a small
   `CommsData` loader) and expose `Data.media(id)`.
3. Add `game/core/data_layer.gd` (engine-free) with:
   - `is_data_cable(cable)`: cable has `data_media` / `kind == "data"`;
   - `validate_link(cable, source_node, target_node, routed_cables, all_nodes)`:
     checks node `data_ports` capacity, matching media, and emits structured
     `{ok, code, message, term}` failures; explicitly rejects power targets/lever
     connectors with a `data_is_not_power` style explanation;
   - port-usage counting helper for deterministically limiting one cable per jack.
   Use terms that resolve in `Glossary.gd`: `Ethernet (RJ45)`, `RS-485`, `CAN bus`,
   `Telemetry`, `Smart meter`, `Microgrid controller`, `Battery management system (BMS)`.
4. Extend `WorkshopState` (`game/core/workshop_state.gd`):
   - `route_to` handles data cables via `DataLayer.validate_link` before marking
     `routed`; invalid data routes set `last_error` and do not advance;
   - add `data_links()`, `data_links_complete()` and `telemetry_text()`; include data link
     summary/telemetry in `summary()`;
   - keep `Electrical`/`Conductor` untouched for data: data cables have no ampacity,
     gauge, voltage class or lever seating.
5. Update `game/core/levels.gd`:
   - add the new nodes, ports, cables and four route steps to `microgrid` and
     `deep_microgrid`; add `board_size`, data-band coordinates, `telemetry` strings and
     update intro/`real_world`/done copy to distinguish power wires from data cables;
   - keep `MAIN_IDS`, `DEEP_IDS`, internal ids, power outputs and snow zones unchanged
     except positioning/copy needed for the data band.
   - Add data notes to `docs/RESEARCH.md` (sources/standards for Ethernet, Modbus
     RS-485/SunSpec, CAN/ISO 11898, BMS telemetry, microgrid controllers, PoE limits) and
     record that data-link behavior is a state/teaching model, not a protocol simulator.

## UI and board rendering tasks

1. `game/scripts/board_view.gd`:
   - draw data ports on nodes with `data_ports` (RJ45 jack for Ethernet; terminal block
     for RS-485/CAN; labels `ETH`, `RS-485`, `CAN`; active LED once linked);
   - draw data cables as a distinct thin, tagged, non-conductor cable style (teal for
     Ethernet, blue for RS-485, violet for CAN) with endpoint plugs; never use gauge
     captions or power-wire colors; support drag preview for data cables;
   - add `monitor` component subtype drawing the data-band panel/telemetry and offline
     state; mark it decor so it is not dimmed or hit-tested;
   - preserve `_draw_connector` geometry (`port_y`, `lever_base_y`, left/right fan
     points) and all existing hit rects/camera behavior. Keep `data_monitor` and nodes
     inside `board_size`.
2. `game/scripts/workshop.gd`:
   - make route input/drag/tap-tap work unchanged for data routes; add new node labels to
     `_node_display`;
   - add `data_links`, `data_link_count`, `telemetry_text` (and breaker-option metadata)
     to `debug_snapshot()` for browser E2E.
3. `game/scripts/Main.gd`:
   - include data telemetry in results modal for levels with data;
   - update headless `--e2e` checks to verify both data levels have 4 links and telemetry;
   - keep menu/level flow unchanged; `Complete House Backup` comes from `Levels.meta`.

## Breaker rating UX task

In `game/scripts/workshop.gd` and `game/core/levels.gd`:

- Add an explicit `Breaker rating` prompt label above the `15 A`, `20 A`, `30 A`
  buttons; keep them visible immediately when a breaker step starts and reopen them on
  tapping the breaker or after a rejection.
- Make each breaker button at least 88 px tall (about 140 x 88 each, 3 buttons fit the
  card row) and keep names `BreakerOption_15`, `BreakerOption_20`, `BreakerOption_30`.
- Shorten the breaker-step instruction so it fits two lines at 115% text (e.g. `Choose
  15 A, 20 A or 30 A. Cover 15.6 A after the 125% margin without exceeding 25 A wire.`).
  Adjust the instruction-card height/spacing as needed without overlapping the bottom
  bar or clipping the Why? button.
- Keep the rules unchanged: 15 A rejected as undersized, 30 A rejected as oversized for
  12 AWG/25 A, 20 A accepted. Ensure `deep_heater` and `deep_house` both use the same UI
  and copy.

## Complete House Backup copy task

- Update `Levels.META["deep_house"]` and `deep_house()`:
  - title `Complete House Backup`
  - phase_label `DEEP WIRING - COMPLETE HOUSE BACKUP`
  - done_text `House backup complete: string, isolation, inverter, battery, breaker and
    grounded AC load all check out. Snow is melting.`
- Search all player-facing strings, tests, docs and VLA notes for `Deep House`/`Deep
  house`; update visible wording and add the copy-guard unit test. Leave internal id
  `deep_house` and E2E button name `Deep_deep_house` unchanged.
- Update `docs/ART_DIRECTION.md`, `DESIGN.md`, `SPECIFICATION.md`, `ROADMAP.md`,
  `CHANGELOG.md`, `docs/PLAYTEST.md`, `docs/VLA_EMULATION_ASSESSMENT.md`,
  `docs/SESSION_LOG.md` and `README.md` where relevant.

## Lever hardware art task

1. Add deterministic generator `tools/art/generate_hardware_assets.py` (Python stdlib
   only, no network/external images) that writes original SVGs under
   `game/assets/hardware/`:
   - `lever-2-housing.svg`, `lever-5-housing.svg` (charcoal polymer body, bevels,
     translucent cover, copper busbar/contact cages, wire-entry slots, screws/test port);
   - `lever-handle-open.svg`, `lever-handle-closed.svg` (large orange hinged lever with
     pivot pin, thumb pad, ribbed grip, clamp foot; open lifted about 55 degrees; closed
     flush and visibly clamping the conductor).
   - Use the existing palette from `docs/ART_DIRECTION.md`; no brand/product marks or
     logos. Document the generator in `tools/art/README.md` and `docs/DEVELOPMENT.md`.
     Commit generated SVGs and their Godot `.import` files after import/export.
2. Update `game/scripts/board_view.gd` `_draw_connector`:
   - draw housing sprites inside the connector rect with `draw_texture_rect` and alpha;
   - place one handle sprite per port at the existing hinge/port coordinates, using the
     open/closed state and preserving the seating animation/port mouth conductor colors;
   - keep port count, rating, strip-length caption, test slot, labels, highlights and
     hit rects unchanged; handle reduced motion and alpha dimming.
3. Add a lightweight asset/unit test verifying required SVGs exist, are non-empty and
   contain no banned product/trademark strings. Refresh browser E2E screenshots and
   inspect First Light, Deep Heater, House Backup, Microgrid and Deep Microgrid for
   physical hardware readability; update `docs/ART_DIRECTION.md` lever spec and
   `tools/store/README.md` source screenshot mapping, then refresh
   `tools/store/sources/` and rerender `artifacts/itch/` if store assets are regenerated.

## CI/CD, VLA and validation

1. Extend `tools/e2e/run_browser_e2e.mjs`:
   - after `deep_heater` starts, assert breaker prompt and three `BreakerOption_*`
     buttons are visible, each at least 88 px tall; keep wrong 15 A rejection and 20 A
     acceptance checks; verify `deep_house` title/done text says `Complete House Backup`
     and never `Deep House`;
   - let generic `route` steps play the new data routes; capture data-layer screenshots;
     assert 4 data links and all three media on `microgrid` and `deep_microgrid`; assert
     telemetry text and results `Data:` line; keep distinct-screenshot threshold and
     existing house/power/SI checks;
   - ensure no `SCRIPT ERROR`, console error or bad log; no VLA evaluation in CI.
2. Add/update unit tests (`test_data_layer.gd`, `test_workshop_state.gd`,
   `test_data.gd`, optional `test_hardware_assets.gd`), and keep `_solve`/all-levels
   checks passing (still 3 main + 4 deep levels, 7 total).
3. Update docs: `docs/RESEARCH.md` (data/control layer + sources), `docs/ART_DIRECTION.md`
   (generated lever sprites, data colors/ports), `DESIGN.md`, `SPECIFICATION.md`,
   `ROADMAP.md`, `CHANGELOG.md`, `docs/PLAYTEST.md`, `tools/e2e/README.md`,
   `docs/VLA_EMULATION_ASSESSMENT.md`, `tools/vla/WHY_WHAT_PROMPT.md`, `AGENTS.md`
   (asset generator + data-layer rules as needed), `README.md` (player-facing summary
   only), `docs/SESSION_LOG.md`.
4. **VLA evaluation is separate:** after CI artifacts exist, run the documented
   manual/model-driven WHY/WHAT review over the new screenshots (breaker discoverability,
   data-layer comprehension, power-vs-data distinction, lever realism) and record
   findings in the assessment/playtest notes. Do not add a CI job or gate publishing on
   it; do not claim a model-driven run happened unless actually performed.
5. Bump `game/core/game_info.gd` version to `0.3.0` if shipping this change as a new
   build (do not reuse the immutable `v0.2.0` release tag). Run required local checks:

```sh
godot --headless --path game --script res://tests/run_unit_tests.gd
godot --headless --path game -- --e2e
# standard Godot build for Web export
godot --headless --path game --export-release "Web" build/web/index.html
node tools/ci/web_smoke.mjs build/web artifacts/web-smoke.png
node tools/e2e/run_browser_e2e.mjs build/web artifacts/browser-e2e
uvx pre-commit run --all-files
/tmp/kilo/opengrep scan --config auto --exclude .godot --exclude build --exclude artifacts --exclude node_modules --error .
```

   Stage changes before OpenGrep; fix all failures. Confirm `publish-itch` remains
   gated only on pre-commit, unit/E2E, web export (smoke + browser E2E) and SAST.
   After merge, update the manual itch.io page/images/disclosure/jam submission steps as
   needed; never put API keys in repo files or logs.

## Acceptance criteria

- `deep_heater` shows a clearly labeled `Breaker rating` row with three >=88 px buttons
  immediately after starting and on breaker tap; CI browser E2E and unit tests prove
  15 A rejected, 30 A rejected, 20 A accepted; VLA notes reflect the same flow.
- No player-visible text says `Deep House`; menu, intro, results and done text say
  `Complete House Backup` / `House backup complete`.
- `microgrid` and `deep_microgrid` each teach and require four data links using
  Ethernet, RS-485 and CAN, show telemetry for power/capacity, and reject data-to-power
  connections; power wiring, snow thaw and results remain correct.
- Lever connectors render as realistic generated hardware sprites in open/closed states;
  hit targets, animation, camera and accessibility unchanged.
- Unit tests, headless E2E, clean Web export, browser smoke, full browser E2E,
  pre-commit and OpenGrep pass; VLA evaluation stays separate and documented.
