# Cold Start: Winter Microgrid Workshop

[![License](https://img.shields.io/badge/license-Apache--2.0-blue?style=flat-square)](LICENSE)
[![Engine](https://img.shields.io/badge/engine-Godot%204.8-478cbf?style=flat-square)](https://godotengine.org)
[![Language](https://img.shields.io/badge/language-GDScript-355570?style=flat-square)](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/)
[![Jam](https://img.shields.io/badge/jam-DTJ36%20%2333-orange?style=flat-square)](https://itch.io/jam/dtj36-33)
[![CI](https://img.shields.io/github/actions/workflow/status/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/ci.yml?style=flat-square&label=ci)](https://github.com/RyansOpenSourceRice/Cold-Start-Winter-Microgrid-Workshop/actions)

A short, browser-first training game about wiring a solar microgrid in winter: route wires, seat them in lever connectors, check polarity and ratings, and melt the snow with the power you deliver.

- **Platform:** Mobile Web and Desktop Web (portrait, 720 x 1280), built with Godot 4.8 and GDScript.
- **Length:** designed for 4 to 10 minutes; the first 2 minutes teach a complete solar-to-wall circuit.
- **Theme:** Modern Simulation meets Winter (Devs That Jam DTJ36 #33).
- **Trademarks:** component names are generic on purpose (lever connector, PV cable coupler, hybrid inverter). No product or brand names are used.
- **Safety:** this is a training aid, not electrical code. Follow local code and a licensed electrician for real work.

## What you do

1. **First Light** - connect one solar panel to the wall through a 2-port lever connector.
2. **House Backup** - wire three panels as a string to a hybrid inverter, a battery and a heater load.
3. **Microgrid** - wire the house feeder, microgrid node and grid-tie disconnect, then watch the pattern repeat across 3 houses per grid and 3 microgrids (27 panels) while the snow melts.
4. **Deep Wiring** - optional panel-by-panel practice: deep solar panel, deep heater load, deep house and deep microgrid, with the same real checks.

Every clickable target has a slow-blinking yellow outline, only the current step’s targets are bright and active, the board camera frames the active target and can pan/zoom, houses show clear `NO POWER` / `CONNECTED` / `POWER ON` lighting, and power reads in SI units (`400 W`, `1.2 kW`, `3.6 kW`). Every move carries a text instruction, and every technical name has a tooltip and a glossary entry.

## Run and test

```sh
# unit tests (headless, no editor UI)
godot --headless --path game --script res://tests/run_unit_tests.gd

# headless end-to-end smoke
godot --headless --path game -- --e2e

# run the game (desktop, dev)
godot --path game

# export the Web build
godot --headless --path game --export-release "Web" build/web/index.html

# browser smoke and full-game scripted VLA playthrough (after Web export)
node tools/ci/web_smoke.mjs build/web artifacts/web-smoke.png
node tools/vla/run_vla.mjs build/web artifacts/vla

# pre-commit suite (lint, spelling, secrets, hygiene)
uvx pre-commit run --all-files
```

Why GDScript and a plain Godot build: Godot 4.8 refuses Web export for C#/.NET projects (`Exporting to Web is currently not supported in Godot 4 when using C#/.NET`). Browser playability is a hard requirement, so the project uses GDScript and the standard (non-mono) Godot 4.8 build for tests and exports. The C#/mono editor can also run and test the project, but it cannot export it to Web.

For local Web exports, install the standard 4.8 web templates from the `Godot_v4.8-stable_export_templates.tpz` archive into `~/.local/share/godot/export_templates/4.8.stable/` (the CI workflow does this automatically and caches the result).

## Publishing

CI publishes the Web build to [itch.io](https://ryansopensourcerice.itch.io/cold-start-winter-microgrid-workshop) with Butler on pushes to `main`, `v*` tags and manual dispatches, after pre-commit, tests, Web export (smoke + full VLA) and SAST pass. It uses repository secret `BUTLER_API_KEY` and variable `ITCH_TARGET` (`owner/game`, channel `html5`). On a new channel, set the game project type to HTML and tick HTML5 / Playable in browser in the itch.io Edit game page; screenshots, store images, disclosure and the jam submission are still manual.

See [AGENTS.md](AGENTS.md) for agent rules and command list, [DESIGN.md](DESIGN.md) for why the project is shaped this way, [SPECIFICATION.md](SPECIFICATION.md) for the behavioral contract, and [ROADMAP.md](ROADMAP.md) for what is next. The full-game VLA playthrough and its real-world emulation assessment are in [tools/vla/README.md](tools/vla/README.md) and [docs/VLA_EMULATION_ASSESSMENT.md](docs/VLA_EMULATION_ASSESSMENT.md).

## AI and asset disclosure

- Built for Devs That Jam DTJ36 #33 with AI assistance (code, copy, generated vector art, tests). AI use and any pre-made assets are disclosed on the itch.io page and jam submission form.
- Third-party components and font licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and inside the game's About and Legal screen.

## License

Apache-2.0. See [LICENSE](LICENSE).
