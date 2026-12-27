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

## First 2 minutes

- [ ] Both lever connectors are tapped, the seating animation plays and can be skipped.
- [ ] The DC lamp lights, power shows 400 W and the snow bar visibly shrinks.
- [ ] The player can say what a lever connector port is and why PV+ and PV- are separate.
- [ ] Results modal appears after the snow thaws; Next starts House Backup.

## Full run (4 to 10 minutes)

- [ ] House Backup: series links, inverter, battery, breaker choice and AC splices are completed without confusion.
- [ ] Microgrid: 5-port connectors, PCC switch and replication across 27 panels are understood.
- [ ] Deep Wiring menu opens; at least one deep mode (Deep House or Deep Microgrid) is completed.
- [ ] Total time for main path is within 4 to 10 minutes for a first-time player.

## Real-world recognition check

- [ ] Show the board to a player and ask them to point to: PV cable coupler, lever connector, breaker, DC isolator, transfer switch, hybrid inverter terminals, junction box.
- [ ] Ask what the printed text on a lever connector means (`2-PORT 30A 600V STRIP 13mm`).
- [ ] Ask why the 15 A and 30 A breakers are both rejected for the 1500 W heater.

## Input and accessibility

- [ ] Mouse and touch both work; drag uses a 28 px movement threshold and taps use 88 px minimum targets.
- [ ] Settings: reduced motion removes blinking, high-contrast labels enlarge wire tags, larger text remains inside cards.
- [ ] Pause (Escape or Pause button) stops the timer and snow melt; Restart resets the level.
- [ ] Every error message is amber/slate with `!` and text, never red.
- [ ] Glossary drawer opens from the workshop and lists entries; `Why?` explains the current term.

## Copy and legal

- [ ] No product or brand names appear anywhere (WAGO, MC4, SolarEdge, Enphase and similar).
- [ ] "Training aid, not electrical code" is visible on the title screen and in About & Legal.
- [ ] AI disclosure and third-party notices are present in About & Legal and on the itch.io page.
