# Cold Start: Winter Microgrid Workshop

[![License](https://img.shields.io/badge/license-Apache--2.0-blue?style=flat-square)](LICENSE)
[![Jam](https://img.shields.io/badge/jam-DTJ36%20%2333-orange?style=flat-square)](https://itch.io/jam/dtj36-33)

A short, browser-first training game about wiring a solar microgrid in winter:
route wires, seat them in lever connectors, check polarity and ratings, and melt
the snow with the power you deliver.

**Play in your browser:** [Cold Start: Winter Microgrid Workshop on itch.io](https://ryansopensourcerice.itch.io/cold-start-winter-microgrid-workshop)

- **Platform:** Mobile Web and Desktop Web (portrait, 720 x 1280).
- **Length:** designed for 4 to 10 minutes; the first 2 minutes teach a complete solar-to-wall circuit.
- **Trademarks:** component names are generic on purpose (lever connector, PV cable coupler, hybrid inverter). No product or brand names are used.

## What you do

1. **First Light** - connect one solar panel to the wall through a 2-port lever connector.
2. **House Backup** - wire three panels as a string to a hybrid inverter, a battery and a heater load.
3. **Microgrid** - wire the house feeder, microgrid node, grid-tie disconnect and low-voltage data links (Ethernet, RS-485 and CAN), then watch the pattern repeat across 3 houses per grid and 3 microgrids (27 panels) while the snow melts.
4. **Deep Wiring** - optional panel-by-panel practice: deep solar panel, deep heater load, complete house backup and deep microgrid, with the same real checks.

## How to play

- Tap the slowly blinking yellow outline on the next target, or drag a cable from its source to its destination.
- Drag empty board space to pan, use the mouse wheel to zoom, and tap `Recenter` to restore the auto-frame.
- Every move has a text instruction, and every technical name has a tooltip and a glossary entry.
- Houses show `NO POWER`, `CONNECTED` or `POWER ON`, and power is displayed in SI units (`400 W`, `1.2 kW`, `3.6 kW`).
- Microgrid levels separate power wiring from data links: Ethernet, RS-485 and CAN cables carry measurements, battery limits and commands, never load current. Data never lands on a lever connector.
- Calm instrumental background music (three original winter-solstice tracks, no lyrics) and soft interface sound effects; Settings -> Sound turns both off or on.
- Settings include reduced motion, sound, high-contrast wire labels and larger text.

## Safety

This is a training aid, not electrical code. Follow local code and a licensed
electrician for real work.

## AI and asset disclosure

- Built for Devs That Jam DTJ36 #33 with AI assistance (code, copy, generated vector art, music, sound effects, tests); no pre-made assets are used. AI use is disclosed on the [itch.io page](https://ryansopensourcerice.itch.io/cold-start-winter-microgrid-workshop) and jam submission form.
- Third-party components and font licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and inside the game's About and Legal screen.

## Development

Source setup, tests, CI, browser E2E and release/publishing notes are for
contributors and live in [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).

## License

Apache-2.0. See [LICENSE](LICENSE).
