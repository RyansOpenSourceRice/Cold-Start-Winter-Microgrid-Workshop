# Third-Party Notices

Cold Start: Winter Microgrid Workshop is licensed under Apache-2.0. This file lists third-party open-source components used by the project. The same information is shown in the game's **About & Legal** screen.

## Runtime and build

| Component | Use | License | Notice |
| --- | --- | --- | --- |
| Godot Engine 4.8 (standard build) | Game engine, GDScript runtime and web export templates | MIT | Copyright (c) Godot Engine contributors. Full license text: <https://godotengine.org/license>. The Godot web export also embeds its own third-party notices; see `THIRD_PARTY_NOTICES` from the Godot distribution. |

The game ships no other runtime libraries: there is no .NET runtime and no bundled plug-in. The web export files (`index.js`, `index.wasm`, `index.pck` and the worklet scripts) are produced by Godot and carry Godot's own notices.

## Development and test tooling (not shipped in the game build)

Development-only tools (pre-commit, Gitleaks, Codespell, OpenGrep, Renovate) run in CI or locally and are not distributed with the game or linked into it. CI also loads Godot 4.8; no other third-party code is part of the build.

## Fonts

No third-party fonts are bundled yet. When fonts are added (Overpass for interface text, Atkinson Hyperlegible as an accessibility option), each will be listed here with its SIL Open Font License 1.1 text in `game/assets/fonts/`.

## Game assets

All artwork, icons and audio are original to this project unless listed above. AI-assisted generation is disclosed on the itch.io page and jam submission form.

## Trademarks

No product or brand names are used for connectors, solar panels, inverters or other hardware. Component names in the game are generic descriptions (for example, "lever connector" and "PV cable coupler").
