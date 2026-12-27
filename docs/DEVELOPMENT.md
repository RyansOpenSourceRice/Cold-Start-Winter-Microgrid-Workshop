# Development and release guide

Developer-facing notes for Cold Start: Winter Microgrid Workshop. Player-facing
information lives in the root [README.md](../README.md).

## Requirements

- Godot 4.8. Use the standard (non-mono) build for Web export; the C#-capable
  mono editor refuses Web export even for this GDScript-only project.
- Web export templates from `Godot_v4.8-stable_export_templates.tpz`, extracted
  to `~/.local/share/godot/export_templates/4.8.stable/`.
- Node 22 with the Playwright Chromium install from `tools/ci/` for browser tests.
- `uvx pre-commit` for lint, spelling, secret scanning and hygiene.

## Run and test

```sh
# fresh checkout: import generated SVG sprites and audio before headless tests
godot --headless --path game --import

# unit tests (headless, no editor UI)
godot --headless --path game --script res://tests/run_unit_tests.gd

# headless end-to-end smoke
godot --headless --path game -- --e2e

# run the game (desktop, dev)
godot --path game

# export the Web build (use the standard Godot build)
godot --headless --path game --export-release "Web" build/web/index.html

# browser smoke and browser interaction E2E (after Web export)
node tools/ci/web_smoke.mjs build/web artifacts/web-smoke.png
node tools/e2e/run_browser_e2e.mjs build/web artifacts/browser-e2e

# regenerate the committed lever-connector SVG sprites (stdlib only)
python3 tools/art/generate_hardware_assets.py

# verify committed music/SFX assets and manifest (no network, no keys)
python3 tools/audio/generate_audio.py --verify

# optional: regenerate audio with keys only in environment variables
# export RUNWARE_API_KEY=...  REPLICATE_API_TOKEN=...
# python3 tools/audio/generate_audio.py

# pre-commit suite (Betterleaks secrets, spelling, hygiene)
uvx pre-commit run --all-files
```

Unit tests include `game/tests/test_data_layer.gd` (Ethernet/RS-485/CAN link
rules, power-vs-data rejection, port capacity, level data completeness and the
Complete House Backup copy guard), `game/tests/test_assets.gd` (generated
lever sprites exist and contain no banned brand names) and
`game/tests/test_audio_assets.gd` (3 music tracks, 7 SFX cues cover every
`Sfx.play` call, files load/size limits, manifest/prompt secrets guard).
Hardware sprite generation and the committed output contract are documented in
[tools/art/README.md](../tools/art/README.md); audio generation, prompts, keys
policy and provenance are documented in [tools/audio/README.md](../tools/audio/README.md).

Why GDScript: Godot 4.8 refuses Web export for C#/.NET projects (`Exporting to
Web is currently not supported in Godot 4 when using C#/.NET`). Browser
playability is a hard requirement, so the project uses GDScript and the standard
Godot 4.8 build for tests and exports.

## CI and testing

- `pre-commit` runs Betterleaks (secret detection), Codespell, YAML/JSON checks
  and file hygiene.
- `test` imports project resources (`godot --headless --path game --import`, required on a fresh checkout for the generated lever SVGs and audio) then runs headless unit tests and the headless E2E smoke.
- `web-export` exports the Web build, runs browser smoke
  (`tools/ci/web_smoke.mjs`), then browser interaction E2E
  (`tools/e2e/run_browser_e2e.mjs`).
- `sast` runs OpenGrep.
- **VLA evaluation is separate from CI/CD E2E.** CI E2E checks functional
  runtime behavior (does the game work). VLA evaluation is a separate manual or
  model-driven action for WHY/WHAT comprehension, instruction and conceptual
  gaps (why a step exists and what it asks). It is not a CI gate. See
  [tools/vla/README.md](../tools/vla/README.md),
  [tools/vla/WHY_WHAT_PROMPT.md](../tools/vla/WHY_WHAT_PROMPT.md) and
  [docs/VLA_EMULATION_ASSESSMENT.md](VLA_EMULATION_ASSESSMENT.md).

Browser interaction E2E details and the read-only `?e2e=1` state feed are in
[tools/e2e/README.md](../tools/e2e/README.md).

## Publishing

CI's `publish-itch` job publishes the Web build to
[itch.io](https://ryansopensourcerice.itch.io/cold-start-winter-microgrid-workshop)
with Butler after the four CI jobs pass on `main`, `v*` tags or manual dispatch.
It downloads the `cold-start-web` artifact and pushes it to channel `html5` with
`--userversion` from `game_info.gd` and `--if-changed`, using repository secret
`BUTLER_API_KEY` and variable `ITCH_TARGET` (`owner/game`).

On a new channel, set the game project type to HTML and tick HTML5 / Playable in
browser in the itch.io Edit game page. Butler uploads appear in the itch.io
Uploads list as `<game>-html5.zip`; do not also drag a manual zip into the same
page or delete/upload duplicates, or two zip uploads accumulate (remove stale
manual uploads such as `cold-start-web-v0.1.0.zip`, keeping only the
Butler-managed HTML5 upload). Screenshots, store/promo images (rendered by
`tools/store/render_itch_assets.mjs`; see `tools/store/README.md`), AI
disclosure and the jam submission remain manual itch.io steps.

## Documentation map

- [AGENTS.md](../AGENTS.md): agent rules and required commands.
- [DESIGN.md](../DESIGN.md): design rationale and deliberate deviations.
- [SPECIFICATION.md](../SPECIFICATION.md): behavioral contract and testing contract.
- [ROADMAP.md](../ROADMAP.md): scope and future work.
- [docs/PLAYTEST.md](PLAYTEST.md): human playtest checklist.
- [docs/SESSION_LOG.md](SESSION_LOG.md): dated implementation history.
- [docs/ART_DIRECTION.md](ART_DIRECTION.md), [docs/RESEARCH.md](RESEARCH.md): art and electrical research.
- [tools/e2e/README.md](../tools/e2e/README.md), [tools/vla/README.md](../tools/vla/README.md): browser E2E and separate VLA evaluation.
- [tools/art/README.md](../tools/art/README.md): generated lever hardware sprites; [tools/audio/README.md](../tools/audio/README.md): generated music/SFX, prompts and manifest; [tools/store/README.md](../tools/store/README.md): itch.io renderer and screenshot sources.
