# Human playtest checklist

Run the exported Web build (`build/web/index.html`, served over HTTP) on a
desktop browser and a phone-sized viewport before each upload. Record the date,
browser, device and timings in the session log. Do not record personal details.

## First 45 seconds

- [ ] Title loads without errors and the "Start the Workshop" button is obvious.
- [ ] Tapping Start shows the First Light intro card; the "In the real world" note is readable without scrolling.
- [ ] Start wiring is tapped within 15 seconds by a first-time player without help.
- [ ] The blinking yellow outline shows the solar panel; the instruction card says what to do.
- [ ] Dragging panel to wall routes the cable as one object; the cable gauge caption is visible.
- [ ] Only the current step's targets are bright and tappable; touching another part of the board does nothing.

## First 2 minutes

- [ ] Both lever connectors are tapped, the seating animation plays and can be skipped.
- [ ] The DC lamp lights, power shows `400 W` and the snow bar visibly shrinks.
- [ ] The player can say what a lever connector port is and why PV+ and PV- are separate.
- [ ] Results modal appears after the snow thaws; only its actions are active; Next starts House Backup.

## Full run (4 to 10 minutes)

- [ ] House Backup: series links, inverter, battery, breaker choice and AC splices are completed without confusion; results show `1.2 kW`.
- [ ] Microgrid: 5-port connectors, PCC switch and replication across 27 panels are understood; results show `3.6 kW` and all nine houses glow yellow with `POWER ON`.
- [ ] Deep Wiring menu opens; at least one deep mode (Deep House or Deep Microgrid) is completed.
- [ ] Deep Heater: tapping the breaker keeps the 15 A / 20 A / 30 A buttons visible; choosing 15 A explains why it is undersized and hides the buttons until the breaker is tapped again.
- [ ] Deep Microgrid: closing a house breaker changes that house from `NO POWER` to `CONNECTED`; after islanding all three show yellow windows and `POWER ON`; HUD/results show `3.6 kW`.
- [ ] No power value anywhere is shown as raw `1500 W`, `3600 W` or `1000 W`.
- [ ] Total time for main path is within 4 to 10 minutes for a first-time player.

## Camera and performance

- [ ] The board camera frames the active target or pair of targets without clipping it, and recentres on each step.
- [ ] Dragging empty board background pans when zoomed/panned; mouse wheel zooms on desktop; the `Recenter` chip appears only after a manual pan and restores the auto-frame.
- [ ] Reduced motion makes camera moves and seating instant; snow still melts and Continue appears.
- [ ] On a phone viewport the board stays clipped inside its area (never overlaps the HUD or instruction card) and the bottom bar/card hide while a results modal is open.

## Real-world recognition check

- [ ] Show the board to a player and ask them to point to: PV cable coupler, lever connector, breaker, DC isolator, transfer switch, hybrid inverter terminals, junction box.
- [ ] Ask what the printed text on a lever connector means (`2-PORT 30A 600V STRIP 13mm`).
- [ ] Ask why the 15 A and 30 A breakers are both rejected for the 1.5 kW heater.
- [ ] After the browser E2E run, use the separate VLA evaluation prompts (`tools/vla/WHY_WHAT_PROMPT.md`, `tools/vla/REAL_WORLD_PROMPT.md`): "Could this VLA agent emulate this in the real world based on this playthrough? If not, what would be needed to gain the skill?" Compare notes with `docs/VLA_EMULATION_ASSESSMENT.md`; record WHY/WHAT gaps separately from CI E2E failures.

## Input and accessibility

- [ ] Mouse and touch both work; drag uses a 28 px movement threshold and taps use 88 px minimum targets in screen space even when the camera is zoomed.
- [ ] Settings: reduced motion removes blinking, high-contrast labels enlarge wire tags, larger text remains inside cards.
- [ ] Pause (Escape or Pause button) stops the timer and snow melt; Restart resets the level; both overlays expose only their own controls.
- [ ] Every error message is amber/slate with `!` and text, never red.
- [ ] Glossary drawer opens from the workshop and lists entries; `Why?` explains the current term and is hidden when no term applies.

## Copy and legal

- [ ] No product or brand names appear anywhere (WAGO, MC4, SolarEdge, Enphase and similar).
- [ ] "Training aid, not electrical code" is visible on the title screen and in About & Legal.
- [ ] AI disclosure and third-party notices are present in About & Legal and on the itch.io page.
