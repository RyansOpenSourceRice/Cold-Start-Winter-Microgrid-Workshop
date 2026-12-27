# Audio generator

`generate_audio.py` produces Cold Start's original music and interface sound
effects, then downloads, edits, loudness-normalizes and verifies them. Final
assets live in `game/assets/audio/`; metadata lives in `audio_manifest.json`.

## Providers and models

| Use | Provider | Model | Files |
| --- | --- | --- | --- |
| Background music (3 instrumental tracks) | [Runware](https://runware.ai/docs/models/minimax-music-2-6) | `minimax:music@2.6` | `game/assets/audio/music/*.ogg` |
| Interface sound effects (7 cues) | [Replicate](https://replicate.com/stability-ai/stable-audio-2.5) | `stability-ai/stable-audio-2.5` | `game/assets/audio/sfx/*.wav` |

Both models generate original audio from text prompts. No samples, loops or
other pre-made audio are used. The music prompts ask for a secular winter
solstice mood (longest night, returning light, frost, warm workshop) and
explicitly forbid vocals, lyrics, speech, choir, bells, hymns, organ and
religious references.

## Regenerate

Set keys only in the environment; never commit them or pass them as CLI
arguments (rotate keys that have been exposed elsewhere):

```sh
export RUNWARE_API_KEY=...          # Runware key
export REPLICATE_API_TOKEN=...      # Replicate key (REPLICATE_API_KEY is also accepted)
python3 tools/audio/generate_audio.py
```

The script needs Python 3, `curl`, `ffmpeg` and `ffprobe`. It stages raw API
downloads in `/tmp/kilo/audio-staging` (override with `--stage-dir`), never in
this repository. The API keys are passed to `curl` through stdin config and
are not written to manifests or logs.

Useful options:

```sh
python3 tools/audio/generate_audio.py --music
python3 tools/audio/generate_audio.py --sfx
python3 tools/audio/generate_audio.py --sfx --only ui_ok --force
python3 tools/audio/generate_audio.py --verify
```

The generator updates `audio_manifest.json` after processing. API failures
return a nonzero exit; Replicate rate limits are retried with bounded backoff.
`--verify` checks files, headers, durations and sizes without network access.

## Processing

- **Music:** Runware returns full-length instrumental clips (no caller duration
  control). Each clip is trimmed to a 78 s section starting at 4 s and made
  seamless with a 2.5 s equal-power tail/head loop crossfade, then loudness
  normalized to about -20 LUFS and encoded as OGG Vorbis stereo 44.1 kHz
  (96 kbps target, each under 1 MiB so the repository large-file hook passes).
  `Sfx` plays the three tracks in fixed order with crossfades. Do not include
  vocals, lyrics, speech or religious music; keep the texture gentle and
  consistent rather than building to a drop.
- **Sound effects:** Replicate generates short single effects with `duration`
  1–2 s, `steps` 8, `cfg_scale` 3 and fixed seeds. Each is converted to mono
  44.1 kHz 16-bit WAV, trimmed to its useful tail (with 6 ms/40 ms fades),
  loudness normalized to about -16 LUFS and kept under 150 KB. `ui_error` is a
  soft muted double-thud, never a buzzer or alarm.

Prompts and seeds are in `prompts.json`; exact prompts, provider IDs, seeds,
durations, sizes and SHA-256 hashes are in `audio_manifest.json`. Raw provider
URLs are deliberately not stored.

## Runtime and tests

`game/core/audio_catalog.gd` is the engine-free catalog of playlist tracks and
cue names. `game/autoload/Sfx.gd` creates the `Music`, `SFX` and `Voice` buses,
loops the playlist in fixed order with crossfades, plays one-shot cues and
respects the Settings Sound toggle (mutes buses and pauses/resumes music).
`tools/audio/generate_audio.py` and the catalog are guarded by
`game/tests/test_audio_assets.gd`; the browser E2E checks audio loading, the
Sound toggle and that all seven cues are exercised.

## Disclosure and licensing

The music and SFX are AI-generated for this project and disclosed in
`THIRD_PARTY_NOTICES.md`, the in-game About & Legal panel, README and the
itch.io page/jam form. They are original assets, not licensed third-party
recordings. Keep the generated outputs and `audio_manifest.json` together if
you redistribute or regenerate them.
