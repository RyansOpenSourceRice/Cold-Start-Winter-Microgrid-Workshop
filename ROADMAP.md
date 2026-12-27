# Roadmap

## Jam cut (Devs That Jam DTJ36 #33, due 2026-12-27 23:00 UTC)

- Three-phase main path: First Light (solar to wall), House Backup (solar plus battery plus load), Microgrid (teach one unit, replicate across 3 houses per grid and 3 microgrids, 27 panels).
- Snow-melt payoff: delivered power melts snow across the microgrid.
- Deep Wiring modes: deep solar panel, deep heater load, complete house backup and deep microgrid.
- Data/control layer (v0.3.0): Ethernet, RS-485 and CAN links from controller to inverter, battery BMS, smart meter/PCC, House 1 relay and transfer switch, with telemetry and explicit power-vs-data checks on Microgrid and Deep Microgrid.
- Testing ladder: headless GDScript unit tests (units, house states, view-frame math, data-layer rules, generated asset/audio guards, audio cue coverage), CI headless E2E and web export artifact, full-game browser interaction E2E in CI (`tools/e2e/`, all 7 levels, SI units, house states, breaker prompt/button sizes, data links/telemetry, active-target gating, audio loading/cue/Sound-toggle checks), separate VLA evaluation action for WHY/WHAT gaps (`tools/vla/`, not a CI gate), human playtest checklist (`docs/PLAYTEST.md`).
- Playtest-feedback polish (v0.2.0): lit off/connected/powered houses, SI prefix display, only-active controls, board camera with pan/zoom/culling, lazy level construction, and a recorded separate VLA real-world emulation assessment (`docs/VLA_EMULATION_ASSESSMENT.md`).
- v0.3.0 polish: Complete House Backup wording, explicit 88 px breaker rating buttons, generated lever-connector hardware sprites, data-layer telemetry/results copy, and expanded unit/browser E2E coverage.
- v0.4.0 audio: three original instrumental secular winter-solstice tracks generated with Runware MiniMax Music 2.6, seven interface SFX generated with Replicate Stability AI Stable Audio 2.5, fixed-order crossfading playlist, Sound toggle mute/pause/resume, generator/prompts/manifest and disclosure.
- Web build pushed to itch.io (Butler CI job `publish-itch`, channel `html5`; first build #2911271, later v0.3.1 and v0.4.0 builds) and submitted to the jam with AI disclosure (no pre-made assets are used; AI-generated music/SFX included). HTML5 channel tagging, HTML project type, page images/disclosure, publishing the draft page, removing the stale manual `cold-start-web-v0.1.0.zip` upload and jam submission remain manual itch.io steps.

## After the jam

- Voice prompts once a provider/model is chosen; music and interface sound effects are complete in v0.4.0. A music track selector or volume sliders are optional polish.
- More practical field tips: strip-length check, strain relief, labelling, isolation and lockout procedure, torque and inspection order.
- Additional microgrid scenarios (grid-tied export, intentional islanding, battery-only outage, a failed string) using the same rules engine.
- Localization, starting with translation keys extracted from the current UI strings.
- Physical-world VLA skill work needs hardware, embodiment, demonstrations and supervision as listed in `docs/VLA_EMULATION_ASSESSMENT.md`; not a software-only jam follow-up.

## Explicitly not planned

- Product or brand names for connectors, panels or inverters in the game.
- Component placement simulation, 3D, or photorealistic electrical physics.
- Multiplayer or leaderboards.
- Utility-scale, three-phase or high-voltage training.
