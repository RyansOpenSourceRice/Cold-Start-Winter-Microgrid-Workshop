# Hardware asset generator

`generate_hardware_assets.py` deterministically writes the original lever-connector
SVG sprites used by the workshop board:

- `game/assets/hardware/lever_2_open.svg`
- `game/assets/hardware/lever_2_closed.svg`
- `game/assets/hardware/lever_5_open.svg`
- `game/assets/hardware/lever_5_closed.svg`

Run from the repository root:

```sh
python3 tools/art/generate_hardware_assets.py
```

It uses only Python's standard library and no external images or fonts. The sprites
show a charcoal polymer shell, translucent inspection cover, copper busbar and
contact cages, wire-entry mouths with strip-gauge ticks, and hinged amber levers
with grip ribs and clamp feet. Open and closed states are separate files so Godot
can draw the existing seating animation without runtime SVG parsing.

The generator and generated SVGs are committed together. Godot writes the matching
`.svg.import` files after `godot --headless --path game --import` or the first
export; commit those too. CI's unit/E2E job runs `godot --headless --path game
--import` on a fresh checkout before loading scripts that `preload` the sprites.
These are original, AI-assisted in-repo assets and are disclosed on itch.io and
the jam form. No product or brand marks may be added.

`BoardView._draw_connector` stretches each sprite into the existing connector
rect and overlays the dynamic port mouths, seated conductor colours, rating/strip
caption and test slot. The port x positions match
`rect.x + rect.w * (i + 1) / (ports + 1)` so hit targets and E2E coordinates stay
stable.
