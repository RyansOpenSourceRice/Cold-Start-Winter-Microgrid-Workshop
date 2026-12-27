# Scripted VLA interaction run

`run_vla.mjs` drives the exported browser build the way a player would: it taps
the screen at real button and board positions, waits for the game to respond,
and saves a screenshot after every action to `artifacts/vla/`.

It is the browser-level interaction rung of the testing ladder (unit tests ->
headless E2E -> scripted VLA interaction -> human playtest). Each step is
reviewed visually from the saved screenshots; the script fails if the game
throws errors or fewer than six distinct screens are observed.

## Run

```sh
godot --headless --path game --export-release "Web" "$PWD/build/web/index.html"
node tools/vla/run_vla.mjs build/web artifacts/vla
```

The run covers the First Light lesson end to end:

1. Title screen
2. Lesson intro card (including the "In the real world" note)
3. Board, awaiting the cable route
4. Panel armed, then PV cable routed to the wall junction
5. PV+ lever connector seated
6. PV- lever connector seated (circuit live, snow melting)
7. Snow thawed, Continue shown
8. Results screen

Outputs: `artifacts/vla/01-title.png` ... `08-results.png` and
`artifacts/vla/vla-summary.json`.

## Notes

- Coordinates are in the game's 720 x 1280 portrait space; the page viewport is
  set to the same size, so CSS pixels and game coordinates match.
- CI runs the same script in the `web-export` job after the smoke check and
  uploads `artifacts/vla` as an artifact.
- A human playtest checklist lives in `docs/PLAYTEST.md`.
