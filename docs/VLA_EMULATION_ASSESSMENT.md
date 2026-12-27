# VLA evaluation: real-world emulation assessment

Date: 2026-12-27. This is a separate VLA evaluation action, not a CI/CD E2E
runtime test. Evidence came from the deterministic browser interaction E2E
runner `tools/e2e/run_browser_e2e.mjs` (then under `tools/vla/` and labeled
scripted VLA for v0.2.0) against the `v0.3.0` Web build: 7/7 levels completed
(3 main + 4 deep), 97 action screenshots in `artifacts/browser-e2e/`,
`browser-e2e-summary.json` with `ok: true`, 720 x 1280 canvas, no page or
console errors, plus the v0.2.0 baseline of 86 screens. The question asked is
recorded in `tools/vla/REAL_WORLD_PROMPT.md`.

CI/CD E2E already covers functional runtime correctness. This evaluation asks
the WHY/WHAT question from `tools/vla/WHY_WHAT_PROMPT.md`: it finds comprehension,
instruction, terminology and real-world transfer gaps, not runtime failures,
and it is not a merge gate.

## What the scripted browser E2E did

- **Title -> First Light**: dragged the bundled two-conductor PV cable from the
  panel to the wall junction, then tapped the PV+ and PV- 2-port lever
  connectors. Result: `Power 400 W`, snow thawed, Continue, results.
- **House Backup**: routed three series links and the battery and heater cables,
  tapped DC+, DC-, BAT+, BAT-, L, N and PE connectors, and closed the circuit.
  Result: `Power 1.2 kW`.
- **Microgrid**: dragged the three-conductor house feeder, tapped 5-port L/N/PE
  connectors, dragged the tie feeder to the grid-tie PCC, tapped the tie
  L/N/PE connectors, routed Ethernet controller->inverter, CAN inverter->BMS,
  RS-485 inverter->PCC meter and Ethernet controller->House 1 relay, and closed
  the PCC. Result: `Power 3.6 kW`, all nine houses (three microgrids x three
  houses) shown with yellow `POWER ON` lighting, four data links and `Data:`
  telemetry in results.
- **Deep Solar Panel**: routed panel leads to the PV junction, seated PV+/PV-,
  and closed the DC isolator. Result: `Power 400 W`.
- **Deep Heater Load** (`DEEP WIRING - ONE AC LOAD`): 15 A / 20 A / 30 A buttons
  were present immediately with the `Breaker rating - choose one:` prompt and
  at least 88 px tall; tapping the breaker kept them visible; 15 A was rejected
  as undersized for the 15.6 A continuous load with the buttons hidden; tapping
  the breaker reopened them; 20 A was accepted; routed the three-conductor
  heater cable, seated L/N/PE one by one and switched the breaker on. Result:
  `Power 1.5 kW`.
- **Complete House Backup** (internal `deep_house`): wired the three-panel
  string, DC isolator, hybrid inverter, battery, 20 A breaker and grounded AC
  heater end to end; intro, menu, results and done text use `Complete House
  Backup` / `House backup complete`, never `Deep House`. Result: `Power 1.2 kW`.
- **Deep Microgrid**: closed House 1, 2 and 3 breakers (each house moved from
  `NO POWER` to `CONNECTED`), dragged the feeder to the PCC, seated tie L/N/PE,
  routed the four data links (including controller->transfer switch Ethernet),
  opened the PCC for the grid outage and closed the transfer switch. Result:
  `Power 3.6 kW`; all three houses lit `POWER ON`; data monitor and results show
  islanded telemetry (`Grid 0 W`, `Battery 82%`, `50 A`, `Islanded 60.0 Hz`).

The run also checked the camera (background pan, mouse-wheel zoom and Recenter
restore the auto-frame), that tapping a non-active house did nothing, that the
intro/results screens exposed only their own buttons, and that no screen showed
raw `1500 W` or `3600 W`.

## 1. Could this VLA emulate this in the real world?

**No.** Based on this playthrough, it has demonstrated procedural sequencing and
screen-level recognition, not real-world wiring skill.

What it actually was: a scripted browser agent. The game exposed a read-only
state feed (active target rectangles, button rectangles, house states, power
text) only at `?e2e=1`; Playwright clicked and dragged at those reported screen
coordinates and saved screenshots for review. The screenshots were not the
action policy, and no manipulation model was trained or evaluated. A VLA that
only reviews these screenshots can describe what to do and spot the equipment,
but cannot do the physical work.

Concrete gaps between the game and a real bench:

1. **No embodiment or dexterity.** The run never stripped 10/12 AWG insulation to
   the 13 mm strip length, twisted or tinned a strand, held a wire while closing
   a hinged lever, applied clamping force, seated a conductor against a stop, or
   used a torque screwdriver on breaker and terminal screws.
2. **No tactile or force feedback.** It cannot feel whether a conductor is
   fully seated, a lever latched, a screw bottomed out, or a connector housing
   is damaged. Clicks land on any part of an oversized hit target; real ports
   are a few millimetres wide with one conductor each.
3. **No measurement loop.** The game asserts the result logically. Real work
   needs a multimeter and insulation tester for continuity, polarity, short
   circuits and earth bonding before energising, and a visual inspection for
   stray strands, wrong strip length, wrong gauge or wrong breaker rating.
4. **No real hazard model.** Real PV strings, batteries, 120/240 V AC, live
   grid ties and islanding can shock, arc, overheat or back-feed a dead utility
   line. The game abstracts all of that into state rules; it does not teach
   lockout/tagout, PPE, de-energised work order, battery handling or emergency
   response, and it is explicitly a training aid, not electrical code.
5. **Rigid bodies vs. deformable objects.** A scripted drag moves a drawn cable
   between two fixed rectangles. Real cables bend, spring back, tangle and need
   strain relief and routing; connectors move unless held in a fixture.
6. **No transfer to new hardware.** The policy is hard-wired to this game's
   target list. A real bench has different connector mouldings, port angles,
   label placement, breaker handles and terminal layouts. Generated lever
   sprites and data jacks improve recognition but remain 2D illustrations, not
   the real clamping mechanism or RJ45/RS-485/CAN connectors.
7. **No data-network commissioning or verification.** The game checks media
   match, one cable per jack and data-to-power separation, but real work needs
   correct IP/Modbus/CAN settings, addressing, termination, shielding,
   isolation, credentials/cybersecurity, firmware and live telemetry checks.
   Data cables also look and plug differently from lever connectors, and a
   real controller must be configured and tested before it is trusted to
   command a breaker, inverter or transfer switch.

## 2. What would be needed to gain the skill?

The realistic target is a **supervised assistive bench robot** (or an agent
driving tool-using primitives under human supervision), starting de-energised
and low-voltage, not an autonomous electrician. A skill ladder:

### Safety boundary and workspace first

- A dedicated training bench with a current-limited/low-voltage DC supply first,
  then de-energised 120 V practice circuits; lockout/tagout, emergency stop,
  fire-safe enclosure, PPE, and a qualified supervisor.
- Real practice hardware: a small PV panel or PV simulator with PV cable
  couplers, 2- and 5-port 30 A lever connectors, 10/12 AWG wire samples, wire
  stripper and cutter, torque screwdriver, DIN-rail 15/20/30 A breakers, DC
  isolator, hybrid inverter/battery trainer or simulator, heater/load, junction
  box, multimeter and insulation tester.
- Fixtures: a board that holds connectors, breakers and cables in fixed,
  camera-visible poses; holders for stripped wire ends.

### Embodiment and tools

- One or two arms/hands with wrist and global cameras, force/torque sensing and
  tool actuation: gripper fingers that can pick a wire, a stripper/crimper that
  can make a 13 mm strip, a lever actuator, a torque-limited screwdriver and a
  probe for the multimeter.
- Enough precision and compliance to insert one conductor into one port without
  bending strands, and enough force control to latch levers and seat terminals
  without crushing housings.

### Perception, state estimation and verification

- Vision (and touch) models for: wire colour/role (PV+, PV-, L, N, PE, BAT+,
  BAT-), connector port occupancy, lever open/closed, printed rating and strip
  length, breaker rating and ON/OFF, strip-length measurement, and cable
  routing. The playthrough screenshots are useful training/review data for
  these labels, but a real model needs images of the actual bench from the
  robot's cameras.
- Closed-loop verification using the multimeter/insulation tester: continuity
  and polarity before energising, no short between L/N/PE or +/-, bonded earth
  to enclosure, then limited-energy power-on and load check. Only after those
  pass is a breaker closed or a transfer switch operated.

### Policy and training

- Teleoperated or human demonstrations of each primitive (strip, inspect, seat,
  clamp, close lever, tighten terminal, probe, toggle breaker) with many object
  poses, wire gauges and lighting conditions; build a dataset of successes and
  recoveries (dropped wire, missed port, over-strip, wrong breaker).
- Train a vision-language-action policy on those primitives plus a high-level
  task planner; add tactile/force-conditioned insertion and a sim-to-real
  randomisation layer for deformable cables, then evaluate on held-out hardware.
- Metrics per subtask: strip length within tolerance, correct port and polarity,
  insertion success without stray strands, correct seating/torque, correct
  breaker choice, continuity/polarity test pass, safe sequencing (de-energised
  work, PCC open before islanding), correct Ethernet/RS-485/CAN port selection
  and telemetry verification. Require independent human sign-off; keep the
  game's `training aid, not electrical code` boundary and never energise a real
  utility interconnection.

### What the planner on this evidence could do tomorrow with supervision

It already recognises the task graph, reads ratings (15 A vs 20 A), chooses
the 20 A breaker for a 12.5 A continuous load on 12 AWG, separates roles and
explains why 15 A is too small. With the workspace above, it could be the
**planner/checklist layer** for a human or robot: "next, strip 13 mm, land PV+
on the separate connector, close the lever, test continuity before closing the
isolator; then connect Ethernet/RS-485/CAN to the right data jacks and verify
the controller sees the meter, inverter, battery BMS and transfer switch." The
physical skills and safety authority still have to be gained with the hardware,
demonstrations, feedback loop and supervision described above.

## v0.3.0 separate WHY/WHAT review notes

Recorded from a manual review of the v0.3.0 browser E2E screenshots and copy;
this was **not** a model-driven VLA run and is not a CI gate.

- **Breaker WHAT gap fixed:** the 15 A / 20 A / 30 A choice is now a visible
  `Breaker rating - choose one:` prompt with 88 px buttons from the first frame
  of One AC Load; the instruction, glossary `Breaker` entry and wrong-choice
  message explain the 125% margin and the 12 AWG limit.
- **Naming gap fixed:** `Complete House Backup` / `House backup complete`
  names the task instead of the ambiguous `Deep House`; the internal id stays
  `deep_house` so links/tests remain stable.
- **Data-layer WHY/WHAT:** `ETH`, `RS-485` and `CAN` tags, distinct cable
  colours, port pills and the data monitor make the next data link visible;
  intro/real-world copy and glossary entries explain that data carries
  measurements, limits and commands, never load current. Remaining follow-up:
  telemetry values are fixed representative copy rather than live consequences
  of the route order, and the game does not teach addressing/termination or
  commissioning checks (documented as a real-world gap above).
- **Hardware recognition:** generated lever sprites show a housing, translucent
  cover, copper contact cages and hinged amber levers with clamp feet; the open
  and closed states are visibly different. A real-world gap remains: no
  stripping, insertion, clamping force or tactile verification is represented.
