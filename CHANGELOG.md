# Changelog

All notable changes to this project are recorded here. Format follows [Keep a Changelog](https://keepachangelog.com/), and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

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

[Unreleased]: https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/commits/main
