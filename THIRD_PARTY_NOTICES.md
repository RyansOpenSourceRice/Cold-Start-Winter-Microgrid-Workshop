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

## Audio

| Use | Provider / model | Files | Notes |
| --- | --- | --- | --- |
| Three instrumental background tracks (`First Light Frost`, `Longest Night Workshop`, `Returning Sun`) | Runware, `minimax:music@2.6` | `game/assets/audio/music/*.ogg` | Original AI-generated instrumental audio; no lyrics, vocals, choir or religious music. Edited to seamless 78 s loops. |
| Seven interface sound effects (`ui_open`, `ui_toggle`, `ui_start`, `ui_pick`, `ui_ok`, `ui_error`, `ui_complete`) | Replicate, `stability-ai/stable-audio-2.5` (version `a61ac8edbb27cd2eda1b2eff2bbc03dcff1131f5560836ff77a052df05b77491`) | `game/assets/audio/sfx/*.wav` | Original AI-generated sound effects, trimmed and normalized. |

The audio is original AI-generated work for this project, not licensed
third-party recordings; no pre-made or downloaded sample packs are used.
Prompts, seeds, provider IDs, durations, byte sizes and SHA-256 hashes are in
`tools/audio/audio_manifest.json`, and the reproducible generation/editing
script is `tools/audio/generate_audio.py`. AI-generated audio is disclosed on
the itch.io page and jam submission form and in the in-game About & Legal copy.

## Game assets

All artwork, icons and audio are original to this project unless listed above. AI-assisted generation (code, copy, vector art, music and sound effects) is disclosed on the itch.io page and jam submission form; no pre-made assets are used.

## Trademarks

No product or brand names are used for connectors, solar panels, inverters or other hardware. Component names in the game are generic descriptions (for example, "lever connector" and "PV cable coupler").
