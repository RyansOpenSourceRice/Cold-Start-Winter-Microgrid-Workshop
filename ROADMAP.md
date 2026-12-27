# Roadmap

## Jam cut (Devs That Jam DTJ36 #33, due 2026-12-27 23:00 UTC)

- Three-phase main path: First Light (solar to wall), House Backup (solar plus battery plus load), Microgrid (teach one unit, replicate across 3 houses per grid and 3 microgrids, 27 panels).
- Snow-melt payoff: delivered power melts snow across the microgrid.
- Deep Wiring modes: deep solar panel, deep heater load, deep house and deep microgrid.
- Testing ladder: headless GDScript unit tests, CI headless E2E and web export artifact, scripted browser VLA interaction run in CI (`tools/vla/`), human playtest checklist (`docs/PLAYTEST.md`).
- Web build published to itch.io and submitted to the jam with AI and pre-made-asset disclosure.

## After the jam

- Voice prompts and sound effects once providers and models are chosen by the maintainer (autoload hooks and audio buses already exist).
- More practical field tips: strip-length check, strain relief, labelling, isolation and lockout procedure, torque and inspection order.
- Additional microgrid scenarios (grid-tied export, intentional islanding, battery-only outage, a failed string) using the same rules engine.
- Automatic publishing to itch.io through the build pipeline once an itch.io API key is supplied.
- Localization, starting with translation keys extracted from the current UI strings.

## Explicitly not planned

- Product or brand names for connectors, panels or inverters in the game.
- Component placement simulation, 3D, or photorealistic electrical physics.
- Multiplayer or leaderboards.
- Utility-scale, three-phase or high-voltage training.
