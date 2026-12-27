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
- [ ] Microgrid: 5-port connectors, PCC switch, Ethernet/RS-485/CAN data links (controller, inverter, battery BMS, PCC meter, House 1 relay) and replication across 27 panels are understood; data monitor shows online telemetry, results show `3.6 kW` and a `Data:` line, and all nine houses glow yellow with `POWER ON`.
- [ ] Deep Wiring menu opens; the fourth item is labelled `Complete House Backup`, not `Deep House`; at least one deep mode (Complete House Backup or Deep Microgrid) is completed.
- [ ] Deep Heater / One AC Load: on starting, the `Breaker rating - choose one:` prompt and three 15 A / 20 A / 30 A buttons are visible and each button is at least 88 px tall; tapping the breaker keeps them visible; choosing 15 A explains why it is undersized and hides the buttons until the breaker is tapped again; 20 A advances.
- [ ] Complete House Backup: no visible text says `Deep House`; intro, phase label, results and done text say `Complete House Backup` / `House backup complete`; the 15/20/30 A breaker prompt behaves as above.
- [ ] Deep Microgrid: closing a house breaker changes that house from `NO POWER` to `CONNECTED`; the four data links are routed before islanding; after islanding all three show yellow windows and `POWER ON`; data monitor shows islanded telemetry (`Grid 0 W`, `82%`, `Islanded 60.0 Hz`); HUD/results show `3.6 kW` and a `Data:` line.
- [ ] Data layer errors: trying to land an Ethernet/RS-485/CAN data cable on a lever connector or a node without that data jack is rejected with an explanation; data cables never add power or power conductors.
- [ ] No power value anywhere is shown as raw `1500 W`, `3600 W` or `1000 W`.
- [ ] Total time for main path is within 4 to 10 minutes for a first-time player.

## Camera and performance

- [ ] The board camera frames the active target or pair of targets without clipping it, and recentres on each step.
- [ ] Dragging empty board background pans when zoomed/panned; mouse wheel zooms on desktop; the `Recenter` chip appears only after a manual pan and restores the auto-frame.
- [ ] Reduced motion makes camera moves and seating instant; snow still melts and Continue appears.
- [ ] On a phone viewport the board stays clipped inside its area (never overlaps the HUD or instruction card) and the bottom bar/card hide while a results modal is open.

## Real-world recognition check

- [ ] Show the board to a player and ask them to point to: PV cable coupler, lever connector, breaker, DC isolator, transfer switch, hybrid inverter terminals, junction box, Ethernet/RJ45 jack, RS-485 port, CAN port, smart meter and data monitor.
- [ ] Ask what the printed text on a lever connector means (`2-PORT 30A 600V STRIP 13mm`) and whether the lever connector now reads as a physical clamp lever rather than a software button.
- [ ] Ask why the microgrid controller needs data links in addition to power wires, and why data cables never land on lever connectors or carry load current.
- [ ] Ask why the 15 A and 30 A breakers are both rejected for the 1.5 kW heater.
- [ ] After the browser E2E run, use the separate VLA evaluation prompts (`tools/vla/WHY_WHAT_PROMPT.md`, `tools/vla/REAL_WORLD_PROMPT.md`): "Could this VLA agent emulate this in the real world based on this playthrough? If not, what would be needed to gain the skill?" Compare notes with `docs/VLA_EMULATION_ASSESSMENT.md`; record WHY/WHAT gaps separately from CI E2E failures.

## Input and accessibility

- [ ] Mouse and touch both work; drag uses a 28 px movement threshold and taps use 88 px minimum targets in screen space even when the camera is zoomed.
- [ ] Settings: reduced motion removes blinking, high-contrast labels enlarge wire tags, larger text remains inside cards.
- [ ] Pause (Escape or Pause button) stops the timer and snow melt; Restart resets the level; both overlays expose only their own controls.
- [ ] Every error message is amber/slate with `!` and text, never red.
- [ ] Glossary drawer opens from the workshop and lists entries; `Why?` explains the current term and is hidden when no term applies.

## Audio

- [ ] Background music starts on the title screen, stays calm and unobtrusive through the workshop, loops/transitions without clicks or gaps, and plays all three tracks in order over time.
- [ ] Music is instrumental with no vocals, lyrics, speech or religious motifs.
- [ ] Sound effects are distinct and soft: modal/panel open, toggle click, start chime, cable pickup, latch/confirm, muted error double-thud (not a harsh alarm), completion chime.
- [ ] Settings -> Sound off immediately mutes music and effects, pauses music and suppresses cues; turning it on resumes music and cues. Default is on.
- [ ] No clipping, loud pop, long silence or audio console error on desktop or mobile Web; volume is comfortable beside voice/reading.

## Copy and legal

- [ ] No product or brand names appear anywhere (WAGO, MC4, SolarEdge, Enphase and similar).
- [ ] "Training aid, not electrical code" is visible on the title screen and in About & Legal.
- [ ] AI disclosure and third-party notices are present in About & Legal and on the itch.io page, including AI-generated music and sound effects and the fact that no pre-made assets are used.
