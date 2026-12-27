# Plan: Winter Solstice Music + SFX, Audio Integration, and itch.io Duplicate Upload Cleanup

## Goal
- Generate 3 original, calm, repeatable, instrumental winter-solstice tracks (no lyrics/vocals, no religious references) with Runware `minimax:music@2.6`.
- Generate sound effects for the existing game cue hooks with Replicate `stability-ai/stable-audio-2.5`.
- Wire music and SFX into the Godot game, E2E/unit tests, disclosure, and v0.4.0 Web release.
- Resolve the itch.io dashboard showing two zip uploads: remove the stale manual `cold-start-web-v0.1.0.zip` and keep only the Butler-managed `html5` upload.

## Security / credentials
- The API keys were pasted into chat; treat both as exposed. Use them only via environment variables `RUNWARE_API_KEY` and `REPLICATE_API_TOKEN` (allow `REPLICATE_API_KEY` as a fallback in the script), and **rotate/revoke both keys after generation**.
- Never write keys, headers, or `.env` content into repository files, plans, docs, logs, or generated manifests. Do not pass keys as command-line arguments. Sanitize generator error output. Run Betterleaks/pre-commit and OpenGrep before committing.
- Raw API responses and downloaded WAV/MP3 files stay in an ignored staging directory (for example `/tmp/kilo/audio-staging`), not in git. Commit only selected final OGG/WAV files, prompts/manifest, generator script, and `.import` files.

## Decisions
- Bundle all 3 music tracks and play them in a deterministic playlist (fixed order, 1→2→3→1), crossfading between tracks. Each track is edit-processed into a seamless loop; no random track selection or time-of-day logic.
- Keep **voice prompts deferred**; this change adds music and the 7 existing SFX cues only.
- Map SFX to existing `Sfx.play(...)` cue names: `ui_open`, `ui_toggle`, `ui_start`, `ui_pick`, `ui_ok`, `ui_error`, `ui_complete`.
- Audio defaults on (`Settings.sound_enabled = true`). Turning Sound off pauses/mutes both music and SFX; turning it on resumes music and re-enables cues.
- Use the existing game palette/mood: calm, warm, tactile workshop; amber error sound no harsh alarm; no choir, bells, hymns, organ, chant, sacred wording, or vocals. Describe the theme as the secular/astronomical winter solstice: longest night, returning light, frost, snow, hearth warmth, and solar power.
- Commit audio generator code and prompts in-repo, matching the existing art-generator rule. No pre-made audio samples; all assets are AI-generated for this project and disclosed as such.

## 1. Generate music (Runware MiniMax Music 2.6)
- Use `POST https://api.runware.ai/v1` with `Authorization: Bearer $RUNWARE_API_KEY` and one task per track:
  - `taskType: "audioInference"`, `model: "minimax:music@2.6"`, UUIDv4 `taskUUID`, `positivePrompt`, `settings: { "instrumental": true }`, documented `outputFormat` (request WAV/FLAC for editing if supported by the schema), and a recorded `seed`.
  - Runware Music 2.6 has no caller-controlled duration (expect a full ~2+ minute clip); cost is per clip. Handle synchronous `data[]` responses and task polling if the response is pending.
- Prompt themes (write full prompts in `tools/audio/prompts.json`; include "instrumental, no vocals, no lyrics, no spoken words, no choir, no religious references, no bells/hymns/organ, secular winter solstice, calm, seamless loopable"):
  1. `first_light_frost` — warm felt piano, soft pad, sparse glassy mallet, gentle button-like pulse; ~72 BPM, C major, snow at first light, unhurried and soothing.
  2. `longest_night_workshop` — low analog pad, soft plucked strings, distant wind/snow texture, warm bass hum; ~68 BPM, D dorian/A minor, cozy workshop on the longest night, steady and quiet.
  3. `returning_sun` — fingerpicked/harmonic guitar or harp-like plucks, mellow synth pad, soft hand percussion, rising warmth; ~76 BPM, F major, the sun returning, hopeful without a big drop.
- Download each clip to staging. Use `ffprobe` to record duration/sample rate/channels; use `ffmpeg` to inspect loop points, trim to a musically clean 64–90 s phrase, and create a seamless loop (equal-power crossfade of the tail into the head, or matching zero-crossing/phrase edit). Normalize to approximately `-20 LUFS` integrated, true peak ≤ `-1.5 dBTP`.
- Encode final music as OGG Vorbis stereo 44.1 kHz, 80–96 kbps (`game/assets/audio/music/<id>.ogg`). Keep each file **under 1024 KB** so the existing pre-commit `check-added-large-files` hook passes; if over, shorten to 60–75 s or lower bitrate, targeting 700–950 KB.
- Commit `.ogg` outputs and Godot `.import` files. Record model, prompt, seed, source URL/asset ID, original/edited durations, loop method, loudness, and checksum in `tools/audio/audio_manifest.json`.

## 2. Generate SFX (Replicate Stable Audio 2.5)
- Use `POST https://api.replicate.com/v1/models/stability-ai/stable-audio-2.5/predictions` with `Authorization: Bearer $REPLICATE_API_TOKEN` and `Prefer: wait` (or poll prediction status/URL until succeeded). First inspect the model schema (`GET /v1/models/stability-ai/stable-audio-2.5` or the Replicate schema page) and pass only confirmed fields; expected inputs include `prompt`, `duration` (1–190 s), `steps` 8, optional `seed`.
- Generate short single-effect clips (`duration` 1–3 s where supported), dry/close, no music, no voice, no long reverb tail:
  | File / cue | Intent |
  | --- | --- |
  | `ui_open.wav` | Soft airy panel/modal open whoosh, 0.25–0.4 s |
  | `ui_toggle.wav` | Gentle tactile toggle detent click, 0.12–0.25 s |
  | `ui_start.wav` | Warm soft two-note start chime with a tiny relay click, 0.4–0.6 s |
  | `ui_pick.wav` | Soft cable/tool pickup tick, 0.15–0.3 s |
  | `ui_ok.wav` | Satisfying lever/latch click plus warm confirmation blip, 0.3–0.5 s |
  | `ui_error.wav` | Soft muted low double-thud/nudge, non-startling and non-buzzer, 0.3–0.5 s (amber, not red-alarm) |
  | `ui_complete.wav` | Calm rising warm 3-note chime + light snow shimmer, 1.0–1.5 s |
- Download outputs to staging; convert to mono 44.1 kHz 16-bit WAV (`game/assets/audio/sfx/<cue>.wav`), trim silence, apply short fade in/out (≥5 ms), normalize to roughly `-16 LUFS` with true peak ≤ `-1.0 dBTP`; each file target <150 KB and hard limit <1024 KB.
- Regenerate any clip that clocks outside its duration, contains voice/music, clips, or is too harsh; record seeds/prompts/checksums in the manifest.

## 3. Generator code and manifest
- Add `tools/audio/generate_audio.py` (Python standard library + `ffmpeg`/`ffprobe` via subprocess; no new pip dependencies required):
  - Reads keys from env only; clear error if missing; never logs secrets.
  - Supports `--music`, `--sfx`, `--only <id>`, `--stage-dir`; retries transient 429/5xx with bounded backoff; validates response JSON and downloads output URLs.
  - Calls `ffmpeg` to trim/loop/normalize/encode and writes manifest metadata; does not commit raw staging files.
  - Can run `--verify` to check final file existence, duration, size, headers, and checksums without API calls.
- Add `tools/audio/prompts.json` (3 music + 7 SFX prompts and target durations) and `tools/audio/audio_manifest.json` (generated metadata, no keys); add `tools/audio/README.md` describing Runware/Replicate model IDs, env vars, processing, license/disclosure notes, and regeneration steps. No `.env` file or key examples with real values.

## 4. Game audio implementation
- Add engine-free catalog `game/core/audio_catalog.gd` with:
  - `MUSIC_TRACKS` entries `{id, path, volume_db}` and fixed `PLAYLIST` order for the 3 tracks.
  - `CUES` map for the 7 cue names → `{path, volume_db}` (verify every `Sfx.play(...)` string in `game/scripts/` is covered).
- Replace stub `game/autoload/Sfx.gd`:
  - Ensure audio buses `Master`, `Music`, `SFX`, `Voice` exist (runtime `AudioServer` setup or valid bus layout resource); set Music around `-14 dB`, SFX around `-6 dB`, Voice unused; keep Master clean; clamp to avoid clipping.
  - Create two music `AudioStreamPlayer` children for crossfade playlist playback; load OGG streams, set `loop` appropriately, on `finished` start next playlist track with ~1 s equal-power-ish volume crossfade. Deterministic order; survive title/workshop/results transitions; start from `Main._ready` (or Sfx with safe browser autoplay unlock).
  - Create a small pool (3) of SFX players; `play(cue)` sets `last_cue` (even when muted), returns if Sound off, loads/plays the mapped WAV on the SFX bus, tracks `cue_play_count` and `played_cues` for E2E. Unknown cue: keep `last_cue` and do not crash.
  - Add `set_sound_enabled(enabled: bool)`: mute Music/SFX/Voice buses via `AudioServer` and pause/resume music players; stop active SFX when muting. Call from settings toggle and apply current `Settings.sound_enabled` at startup.
  - Keep `voice(key)` stub; no voice assets.
  - Add `debug_snapshot()` returning `{sound_enabled, music_tracks, music_track, music_playing, music_muted, last_cue, cue_play_count, played_cues}` for headless/browser E2E; no buffers or secrets.
- Update `Main.gd`:
  - Start music after shell construction; add `Sfx.set_sound_enabled(v)` in the Sound toggle callback and keep `Settings.sound_enabled` updated.
  - Change Sound setting explanation to accurately cover what exists, e.g. "Turns interface sound effects and background music on or off. Voice prompts are not included."
  - Update About & Legal AI/asset copy to mention AI-generated music and sound effects while preserving the v0.3.1 fix ("all gameplay assets are original to this project; no pre-made assets are used; AI-assisted creation, including generated vector art/audio, is disclosed on the itch.io page").
  - Add `audio` from `Sfx.debug_snapshot()` to `_e2e_snapshot()`; add headless smoke checks that 3 music streams/cue catalog entries are loaded and music starts.
- Audio resources: add `game/assets/audio/music/*.ogg` + `.import`, `game/assets/audio/sfx/*.wav` + `.import`; run `godot --headless --path game --import` to generate import files and commit them. No export preset filter change needed if `all_resources` includes audio; verify exported PCK contains audio.

## 5. Tests and E2E
- Add `game/tests/test_audio_assets.gd` (add to `SUITES` in `run_unit_tests.gd`):
  - Catalog has 3 tracks and 7 cues; every script `Sfx.play("...")` cue has a catalog entry; files exist, have expected headers/signatures, size ≤ 1024 KB music / ≤ 150 KB SFX targets, and load as `AudioStream` after import.
  - Manifest contains model IDs, seeds, prompts, no key patterns; prompts include `instrumental` and no-lyrics/no-religious constraints.
- Update `test_game_info.gd` version checks for v0.4.0 and About copy checking the audio disclosure/no-pre-made wording.
- Extend `tools/e2e/run_browser_e2e.mjs`:
  - On title: `audio.music_tracks === 3`, music started.
  - Open Settings from title, toggle Sound off and assert `audio.sound_enabled === false` + music muted + a subsequent `Sfx.play` does not increment cue count; toggle back on, assert resumed; close Settings. Capture a Settings screenshot if desired and update documented screen count.
  - Play through as before; assert `played_cues` includes `ui_open`, `ui_toggle`, `ui_start`, `ui_pick`, `ui_ok`, `ui_error`, `ui_complete` (wrong-breaker step already triggers error).
  - Keep console/page error checks; verify Web audio loads with no bad logs.
- Run required commands:
  - `godot --headless --path game --import`
  - unit tests (`run_unit_tests.gd`)
  - `godot --headless --path game -- --e2e`
  - `~/.local/bin/godot-std --headless --path game --export-release "Web" "$PWD/build/web/index.html"`
  - `node tools/ci/web_smoke.mjs build/web artifacts/web-smoke.png`
  - `node tools/e2e/run_browser_e2e.mjs build/web artifacts/browser-e2e`
  - `uvx pre-commit run --all-files` and OpenGrep SAST.
- Manually verify with `ffprobe`/`ffmpeg` (duration, loop seam, loudness, peaks, file sizes) and add audio items to `docs/PLAYTEST.md` for a human listening check (calm, repeatable, no clipping, distinct cues, mute toggle); do not claim subjective audio quality beyond automated checks and note human listen sign-off is manual.

## 6. Version, docs, release
- Bump to `0.4.0` in `game/core/game_info.gd`, `game/project.godot`, `game/core/data/electrical.json`, `game/core/data/comms.json`, `CITATION.cff`, `SPECIFICATION.md`; update About E2E expected version string and unit expectations. Do not reuse prior tags.
- Update `CHANGELOG.md` (`[0.4.0]` Added/Changed/Fixed), `ROADMAP.md` (music/SFX generated; voice still deferred), `README.md` (audio/AI disclosure), `AGENTS.md` (audio generator/keys/no-premade rule), `DESIGN.md`, `SPECIFICATION.md` (audio contract, buses, playlist, cues, sound toggle), `docs/ART_DIRECTION.md` (audio direction), `docs/DEVELOPMENT.md` (audio regeneration with env vars; never commit keys), `docs/SESSION_LOG.md`, `docs/PLAYTEST.md`, `THIRD_PARTY_NOTICES.md` (Runware MiniMax Music 2.6 + Replicate Stability AI Stable Audio 2.5, AI-generated original audio, manifest reference; no third-party samples), `tools/audio/README.md`, and issue #3 note/comment.
- Commit on a new branch from current `main`, open PR, wait for all required CI checks (pre-commit/Betterleaks, OpenGrep, unit/E2E, web export), merge, watch `publish-itch` push `0.4.0` to channel `html5`, create immutable `v0.4.0` release with `cold-start-web-v0.4.0.zip`, screenshots/store/promo assets (and updated About/Settings screenshots if applicable), verify tag CI, and comment issue #2. Do not expose keys in commands/logs.

## 7. itch.io duplicate uploads cleanup (manual dashboard)
- The dashboard currently shows `cold-start-web-v0.1.0.zip` (old manual upload) alongside `cold-start-winter-microgrid-workshop-html5.zip` (Butler-managed `html5` upload; both appear as zip files in the uploads list).
- Fix manually: delete `cold-start-web-v0.1.0.zip` and any other stale/manual zip via its red Delete link; keep only the Butler-managed `cold-start-winter-microgrid-workshop-html5.zip`; ensure that upload has the `html5` tag, HTML5/Playable in browser checked, and the 720×1280 embed configured. Do not drag the GitHub release zip into itch.io while Butler is managing the `html5` channel, otherwise a second zip upload appears again. Verify the uploads list has exactly one file after cleanup and note it in issue #2.
- Butler's upload name (`cold-start-winter-microgrid-workshop-html5.zip`) is expected; it is the single canonical HTML5 build.

## Acceptance criteria
- [ ] 3 original instrumental winter-solstice tracks generated, edited to seamless loops, calm/non-religious/no-lyrics, under 1 MB each, playing in a deterministic crossfading playlist.
- [ ] 7 SFX generated and mapped to all existing `Sfx.play` cues, with soft error sound and working Sound toggle mute/pause/resume.
- [ ] Generator, prompts, manifest, final audio, `.import` files, and disclosure docs are committed; no secrets in repo or logs; keys rotated.
- [ ] Unit tests, headless E2E, Web export/smoke, browser E2E (audio checks/cues), pre-commit with Betterleaks, and OpenGrep pass; CI and `publish-itch` pass for v0.4.0.
- [ ] `v0.4.0` release created with refreshed assets; issue #2/#3 updated.
- [ ] itch.io uploads list contains only the single Butler-managed HTML5 zip; old `cold-start-web-v0.1.0.zip` removed.

## Out of scope
- Voice prompts/narration, lyrics/vocals, a music-track selector UI, new sound cues beyond the 7 existing hooks, and automated subjective audio-quality judgement (human playtest check remains manual).
