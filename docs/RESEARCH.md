# Research: Cold Start - Winter Microgrid Workshop

Reference values, sources and simplifications behind `game/core/data/electrical.json`. **The game is a training aid, not electrical code.** Numbers are representative residential examples chosen to be internally consistent; confirm any real installation with the local code and a licensed electrician.

## 1. Typical residential solar microgrid topology

```
PV modules (3 x 400 W in series per house)
   |  PV+ red / PV- black, 10 AWG PV wire
   v
DC isolator (2-pole, 25 A / 600 V DC)                  NEC 690.13, 690.15; IEC 62548-1
   |  PV DC string: Vmp 93.0 V, Voc 111.0 V
   v
Hybrid inverter (PV MPPT 60-450 V; 48 V battery port; 1.5 kW AC out; anti-islanding)
   |  BAT+ red / BAT- black, 8 AWG, 50 A 2-pole DC breaker
   v
Battery 48 V class (51.2 V nominal, 100 Ah, BMS)
   |
   |  AC out, 120/240 V split phase
   v
Critical-load panel (essential loads) -- 20 A 1-pole branch, 12 AWG --> 120 V 1500 W heater
   |
   |  grid-tie breaker (15 A 2-pole at 240 V) + PCC + anti-islanding / transfer switch
   v
Main service panel (100 or 200 A, 120/240 V) -- meter -- utility grid (PCC)
```

- **PV side:** panels in series add voltage and keep one panel's current. The string feeds the hybrid inverter's solar input. A 2-pole DC isolator separates the string from the inverter (NEC 690.13, 690.15; IEC 62548-1).
- **Battery side:** the battery connects to the hybrid inverter through a DC breaker; the BMS is the battery's own last-resort disconnect. The game models 30 A battery current (about 1.44 kW DC at 48 V), carried by 8 AWG cable and protected by a 50 A breaker.
- **AC side:** the inverter's backup output feeds a critical-load panel holding only essential loads (the 1500 W heater); the main service panel supplies everything else. The grid-tie breaker connects the inverter to the main panel busbar at the point of common coupling (PCC).
- **Grid interaction:** a grid-tied inverter runs in parallel with the utility. UL 1741 / IEEE 1547-2018 require anti-islanding so it stops energizing the grid when the utility is down. Running islanded needs an explicit transfer switch (NEC Article 702) or a hybrid inverter with built-in backup transfer. Keeping the PCC closed and exporting while the grid is absent is a fault.

### Grounding and bonding path

PV module frames and rails -> equipment grounding conductor (EGC) -> DC isolator and inverter enclosures -> critical-load panel EGC bar -> main service panel EGC bar -> grounding electrode conductor -> grounding electrode (rod or concrete-encased Ufer). The neutral (grounded conductor) is bonded to earth at the service only (NEC 250.24); in islanded mode the inverter is a separately derived source and must bond neutral to ground (NEC 250.30), which many hybrid inverters do with an internal relay. The EGC carries fault current only and is never a normal current path (NEC 250.4, 250.118, 690.43).

## 2. Wire and ampacity reference

### Ampacity table (NEC 310.16, copper, 75 degC column)

| AWG | 60 degC (A) | 75 degC (A) | 90 degC (A) | NEC 240.4(D) OCPD cap |
| --- | --- | --- | --- | --- |
| 14 | 15 | 20 | 25 | 15 A |
| 12 | 20 | 25 | 30 | 20 A |
| 10 | 30 | 35 | 40 | 30 A |
| 8 | 40 | 50 | 55 | none (50 A ampacity) |
| 6 | 55 | 65 | 75 | none (65 A ampacity) |
| 4 | 70 | 85 | 95 | none (80 A next standard) |
| 2 | 95 | 115 | 130 | none (110 A next standard) |

Method: the table above is NEC 310.16 for not more than three current-carrying conductors in a raceway or cable at 30 degC ambient. The game uses the **75 degC column**, assuming terminals rated 75 degC (NEC 110.14(C)); if terminals are only 60 degC rated, the 60 degC column applies. PV wire is 90 degC rated (10 AWG = 40 A), but the game derates it to the 75 degC value of 35 A. For 14 AWG the game stores the effective 15 A small-conductor cap (NEC 240.4(D)) instead of the 20 A table value; 12 AWG is stored at 25 A with a separate 20 A OCPD cap. IEC 60364-5-52 has equivalent installation-method tables; the game does not implement IEC derating.

### Colour conventions

- **NEC 2023 (North America):** grounded conductor (neutral) white or gray (NEC 200.6); EGC green, bare, or green with yellow stripes (NEC 250.119); ungrounded (line) conductors have no mandated colour, so black is typical and red is the second leg; they must still be identified per circuit and voltage (NEC 210.5(C)).
- **PV DC:** NEC 690.31 requires DC conductors to be identified at terminations, connections and splices (colour coding, tape or tags) but does not mandate red/black. Red = positive and black = negative is PV trade practice and the game's choice.
- **IEC/EU:** single-phase line brown, neutral blue, protective earth green-yellow (IEC 60445). IEC 60445:2021 gives DC line conductors as red (positive) and white (negative); PV practice still commonly uses red/black.
- The game uses NEC colours on wires and stores the IEC alternative in `colour_iec`; colour is a teaching and display aid, not a core rule.

### Game wire table (mirrors `game/core/data/electrical.json`)

| Wire id | Role | Class | AWG | Colour (NEC / IEC) | Ampacity at 75 degC | Max OCPD | Use and check |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `pv_pos_10awg`, `pv_neg_10awg` | PV+, PV- | pv_dc | 10 | red / black (IEC white for -) | 35 A | 30 A | String Isc 13.6 A -> max current 17.0 A -> needs 21.25 A; passes; 25 A DC OCPD |
| `bat_pos_8awg`, `bat_neg_8awg` | BAT+, BAT- | battery_dc | 8 | red / black | 50 A | 50 A | Game battery 30 A -> needs 37.5 A; passes with 50 A breaker |
| `bat_pos_4awg`, `bat_neg_4awg` | BAT+, BAT- | battery_dc | 4 | red / black | 85 A | 80 A | Upgrade comparison; more than a 1.5 kW inverter needs |
| `bat_pos_2awg`, `bat_neg_2awg` | BAT+, BAT- | battery_dc | 2 | red / black | 115 A | 110 A | For a 3 kW inverter (75.8 A -> 94.7 A); 100 A breaker |
| `ac_line_12awg`, `ac_neutral_12awg`, `ac_pe_12awg` | L, N, PE | ac | 12 | black, white, green / brown, blue, green-yellow | 25 A | 20 A | Heater 12.5 A -> needs 15.625 A; passes with 20 A breaker |
| `ac_line_14awg`, `ac_neutral_14awg`, `ac_pe_14awg` | L, N, PE | ac | 14 | black, white, green / brown, blue, green-yellow | 15 A (capped) | 15 A | 240 V 1500 W heater (6.25 A) passes with 15 A 2-pole; fails for the 120 V heater |
| `ac_line_10awg`, `ac_neutral_10awg`, `ac_pe_10awg` | L, N, PE | ac | 10 | black, white, green | 35 A | 30 A | 30 A feeder comparison |
| `ac_line_8awg`, `ac_neutral_8awg`, `ac_pe_8awg` | L, N, PE | ac | 8 | black, white, green | 50 A | 50 A | 3-house 120 V feeder: 37.5 A -> needs 46.9 A; 50 A breaker |

### Continuous load, breaker sizing and PV rules

1. **Continuous load:** NEC Article 100 defines a continuous load as one where the maximum current is expected to continue for 3 hours or more. Branch-circuit conductors and overcurrent devices must be at least 125% of the continuous load (NEC 210.19(A)(1), 210.20(A)). Equivalently, a continuous load may use at most 80% of the circuit rating (80% = 1 / 1.25).
2. **Breaker protects the wire:** pick the next standard rating (NEC 240.6(A)) at or above the required load current, but not above the conductor ampacity or the NEC 240.4(D) small-conductor cap. Example: 15.625 A required -> 20 A breaker -> 12 AWG (25 A, capped at 20 A), not 14 AWG (capped at 15 A).
3. **PV circuits:** maximum circuit current = Isc x 1.25 (NEC 690.8(A)(1)); conductors and OCPD must be at least that x 1.25 again (NEC 690.8(B), 690.9(B)), an overall 1.5625 x Isc. A single string may omit string OCPD where the conductors have ampacity for the maximum current and no external source can backfeed (NEC 690.9 exception); the game therefore shows the 25 A DC OCPD as optional and uses the 25 A DC isolator as the main-path device.
4. **Connector:** total current through a lever connector must not exceed its rating; one conductor per port; one voltage class per connector; wire must be inside the connector's accepted AWG range. The game uses the 6 mm2 class connector rated 30 A / 600 V (UL 486C), which accepts 20-10 AWG.
5. **EGC:** the equipment grounding conductor is sized to the OCPD by NEC Table 250.122: 14 AWG for 15 A, 12 AWG for 20 A, 10 AWG for 60 A, 8 AWG for 100 A.

## 3. Lever connector facts

Verified from public lever-connector datasheets. Two wire-size classes exist; the game uses the 6 mm2 class because 10 AWG PV wire does not fit the compact class.

| Property | Compact 4 mm2 class | 6 mm2 class (game default) |
| --- | --- | --- |
| Ports | 2, 3 and 5 | 2, 3 and 5 (game stores 2 and 5) |
| Accepted wire | 0.14-4 mm2 (24-12 AWG) flexible; 0.2-4 mm2 solid | 0.5-6 mm2 (20-10 AWG) |
| Strip length | 11-12 mm (0.43-0.47 in) | 12-14 mm (0.47-0.55 in); game value 13 mm |
| IEC/EN rating | IEC 60998: 32 A, 450 V, 85 degC ambient | EN 60664: 41 A, 450 V, 85 degC max |
| UL rating | UL 486C: 20 A, 600 V, 105 degC working | UL 486C: 30 A, 600 V |
| Game rating | not stored in JSON; documented for deep-mode diagnosis | `rating_a` 30, `rating_v` 600, `strip_length_mm` 13 |

- **"32 A / 600 V class" needs care.** No single public lever-connector datasheet was found that pairs 32 A with 600 V. The compact class is 32 A at 450 V under IEC 60998 and 20 A at 600 V under UL 486C; the 6 mm2 class is 41 A at 450 V (EN 60664) and 30 A at 600 V (UL 486C). The game stores both standard ratings on each connector and enforces the lower pair: 30 A / 600 V (UL 486C) for the 6 mm2 class. Every game circuit is below 122 V, so both voltage ratings pass.
- **One conductor per port:** a 2-port connector holds at most 2 conductors and a 5-port at most 5. Two wires in one port is not allowed and is a rejection reason in the game.
- **Lever open / closed:** lever open raises the clamp, so the conductor is free and the port does not conduct; lever closed presses the clamp onto the stripped conductor, holds it and conducts. Some designs let solid wire be pushed in with the lever closed; stranded wire needs the lever open. Push the conductor fully to the back of the connector and check through the transparent housing.
- **Test port:** a small opening for a voltage or continuity probe lets you test a joint without opening the splice. The game exposes `test_port: true`.
- **Strip length:** too short and the clamp misses copper (high resistance, heat); too long and bare copper is exposed outside the housing. Use 12-14 mm for the 6 mm2 class and 11-12 mm for the 4 mm2 class.
- **Ratings depend on wire range and ambient:** the 30 A rating assumes a conductor in the accepted range. It is not a battery main-cable splice at 30 A continuous: a real continuous 30 A circuit needs the 125% margin (37.5 A), so battery cables should land on breaker and inverter terminals or a higher-rated connector. The game's 30 A battery splice sits exactly at the connector limit as a simplification.

## 4. Reference example numbers for the game

### PV panel and 3-panel string

- Panel: 400 W; Voc 37.0 V; Vmp 31.0 V; Isc 13.6 A; Imp 12.9 A. Check: 31.0 x 12.9 = 399.9 W (rounds to 400 W); fill factor 399.9 / (37.0 x 13.6) = 0.795; Imp / Isc = 0.949.
- Three panels in series (one house): Vmp = 3 x 31.0 = **93.0 V**; Voc = 3 x 37.0 = **111.0 V**; Imp stays **12.9 A**; Isc stays **13.6 A**; power = 3 x 399.9 = **1199.7 W** (nameplate 3 x 400 W = 1.2 kW).
- Cold check: at -10 degC with a Voc coefficient of -0.27%/degC, Voc = 111.0 x [1 + 0.0027 x (25 - (-10))] = 111.0 x 1.0945 = **121.5 V**. Hot check: at 60 degC cell with a Vmp coefficient of -0.35%/degC, Vmp = 93.0 x [1 - 0.0035 x 35] = **81.6 V**.
- Inverter PV window: MPPT **60-450 V**, start-up 60 V, max Voc **500 V**, max input current 16 A, max Isc 20 A, max PV power 2000 W. Checks: 81.6 V <= 93.0 V <= 450 V; 121.5 V < 500 V; 12.9 A <= 16 A; 13.6 A <= 20 A.
- String current and OCPD: max circuit current = 13.6 x 1.25 = **17.0 A** (NEC 690.8(A)(1)); conductor and OCPD need 17.0 x 1.25 = **21.25 A** (NEC 690.8(B), 690.9(B)). 10 AWG at 75 degC is 35 A, capped at 30 A OCPD by NEC 240.4(D), so 25 A 2-pole DC OCPD fits; 10 AWG passes.

### 120 V heater branch (main path)

- Resistive heater, power factor 1.0: I = P / V = 1500 / 120 = **12.5 A**.
- Continuous load: required = 12.5 x 1.25 = **15.625 A** (NEC 210.19(A)(1), 210.20(A)).
- Breaker: next standard rating at or above 15.625 A is **20 A** (NEC 240.6(A)); 80% of 20 A = 16 A >= 12.5 A.
- Wire and breaker coordination: 12 AWG at 75 degC = 25 A >= 15.625 A; NEC 240.4(D) caps 12 AWG at 20 A OCPD; 20 A <= 20 A. So **12 AWG line, neutral and PE with a 20 A single-pole breaker**. PE 12 AWG per NEC Table 250.122 for a 20 A OCPD.
- Why not 14 AWG: 14 AWG is capped at a 15 A breaker by NEC 240.4(D), and 15 A < 15.625 A. Its 20 A table ampacity can look adequate, which is why the small-conductor cap matters.
- Lever connector: 12.5 A (15.625 A sizing) through a 30 A connector, 12 AWG inside the 20-10 AWG range: passes.

### Optional 240 V heater

- 240 V 1500 W: I = 1500 / 240 = **6.25 A**; continuous required = 6.25 x 1.25 = **7.8125 A**.
- **15 A 2-pole breaker** (next standard size); **14 AWG** line, line and PE (stored 15 A effective; 80% of 15 A = 12 A >= 6.25 A); PE 14 AWG per NEC Table 250.122. Not used on the main path.

### 48 V battery and battery cables

- Battery: 48 V class, 16-cell LiFePO4, **51.2 V nominal**, operating 44-57 V, **100 Ah**, 4.8 kWh at 48 V (5.12 kWh at 51.2 V), BMS 100 A continuous discharge, 50 A charge.
- Hybrid inverter 1.5 kW continuous, 90% efficiency: DC input = 1500 / 0.90 = 1667 W. At 48 V = 34.7 A; at 44 V low line = **37.9 A** (design case). With 125%: 37.9 x 1.25 = **47.4 A**.
- **8 AWG** at 75 degC = **50 A** (80% = 40 A >= 37.9 A), with a **50 A 2-pole DC breaker** (47.4 A <= 50 A <= 50 A). This is the game's battery cable; the level shows 30 A (1.44 kW DC), which needs 37.5 A after 125% and also fits.
- Upgrade comparisons: **4 AWG** = 85 A (next standard breaker 80 A) for longer runs or extra load; **2 AWG** = 115 A (breaker 100 A; next standard 110 A) is what a **3 kW** inverter needs: 3000 / 0.90 / 44 V = 75.8 A; x 1.25 = 94.7 A; 4 AWG (85 A) fails, 2 AWG (115 A) passes with 100 A.
- Lever connectors are not rated for battery main cables: 30 A is the connector limit and a 3 kW battery current (75.8 A) is far above it.

### Grid tie, AC panel and microgrid scale

- Inverter AC output 1.5 kW; at 240 V, grid-tie current = 1500 / 240 = **6.25 A**; x 1.25 = **7.8125 A** -> **15 A 2-pole grid-tie breaker** on 14 AWG (12 AWG also acceptable and allows 20 A). (At 120 V: 12.5 A x 1.25 = 15.625 A -> 20 A 1-pole on 12 AWG.)
- Main service panel: 120/240 V single phase, 100 A main (or 200 A). A 100 A main plus a 15 A backfeed = 115 A <= 120% of a 100 A busbar (120 A), so the NEC 705.12 load-side busbar rule is satisfied; not enforced by the core.
- Microgrid scale: 3 houses per grid x 3 microgrids = 9 houses x 3 panels = **27 panels** = 10.8 kW nameplate. The game's tie feeder is modelled at 15 A at 240 V on 12 AWG (20 A class).
- If all three houses' 120 V heaters shared one 120 V feeder: 3 x 12.5 = **37.5 A**; x 1.25 = 46.9 A -> 50 A breaker and 8 AWG. That exceeds the 30 A lever connector, so a real feeder is a separate protected circuit or distribution block, not a lever splice.

## 5. Glossary expansion

Existing 20 terms (keep in `game/autoload/Glossary.gd`): PV, Solar panel, Microgrid, Lever connector, Port, Conductor, AWG, Polarity, Series, Inverter, Hybrid inverter, Battery, Load, Heater, Breaker, String, Grid, PCC, Islanding, Grounding. The 45 terms below are the missing additions for `Glossary.gd` and the tooltip drawer.

| Term | Plain-language definition | Why it matters | Standard / source |
| --- | --- | --- | --- |
| DC (direct current) | Current that flows in one direction, like the output of a solar panel or a battery. | PV strings and batteries are DC circuits with their own polarity and disconnect rules. | NEC 690; IEC 62548 |
| AC (alternating current) | Current that reverses direction many times a second (60 Hz in North America, 50 Hz in Europe). | Household appliances and the grid use AC, so the inverter is the DC/AC boundary. | NEC 705; IEEE 1547 |
| Voltage class | A group of circuits that may share connectors and rules: PV DC, battery DC or AC. | Mixing classes in one connector can energize the wrong insulation or bypass a protective device. | NEC 690, 705; IEC 60364 |
| Ampacity | The maximum current a conductor can carry continuously without overheating, in amperes. | Wire gauge, insulation temperature and installation method set ampacity; the breaker must not exceed it. | NEC 310.16; IEC 60364-5-52 |
| Continuous load | A load whose maximum current is expected to last 3 hours or more. | Heaters are continuous loads, so conductors and breakers are sized at 125%. | NEC Article 100, 210.19(A)(1), 210.20(A) |
| 80% continuous-load rule | A continuous load may use at most 80% of a circuit's rated current (the inverse of 125% sizing). | A 20 A circuit carries at most 16 A continuous; the 1500 W heater draws 12.5 A and fits. | NEC 210.19(A)(1), 210.20(A) |
| Overcurrent | Current larger than the circuit's safe rating, caused by overload, short circuit or ground fault. | Overcurrent heats conductors and starts fires; the protective device must clear it. | NEC Article 240 |
| Overcurrent protective device (OCPD) | A breaker or fuse that opens a circuit when current exceeds its rating. | It protects the wire, not the appliance, so it sits between load current and wire ampacity. | NEC 240.4, 240.6(A) |
| Small-conductor rule | NEC 240.4(D) limits the breaker on 14 AWG copper to 15 A and on 12 AWG copper to 20 A. | It is why 14 AWG fails for the 1500 W heater even though its table ampacity looks adequate. | NEC 240.4(D) |
| Disconnect (DC isolator) | A switch that opens a circuit so equipment can be worked on safely; a PV DC isolator is usually a 2-pole switch rated for DC arcs. | A PV string must be separated from the inverter by a visible disconnect. | NEC 690.13, 690.15; IEC 62548 |
| Transfer switch | A listed switch that connects a load to either the utility or the backup source, never both at once. | It makes islanded operation explicit and prevents energizing dead utility lines. | NEC Article 702; IEEE 1547 |
| Anti-islanding | Automatic protection that stops a grid-tied inverter from exporting when the utility grid is de-energized. | It protects line workers; the game triggers it when the PCC stays closed and exporting while the grid is absent. | IEEE 1547-2018; UL 1741 |
| Critical load | Equipment that must keep running during an outage, such as a heater, fridge or medical device. | The critical-load panel and battery size are chosen from the loads the battery must carry. | NEC Article 702; IEEE 1547 |
| Critical-load panel | A subpanel fed by the inverter backup output that supplies only the essential loads. | Keeping non-critical loads out lets a 1.5 kW inverter and 4.8 kWh battery carry the heater. | NEC Article 408, 702 |
| Service panel (main service panel) | The main distribution panel where utility power enters, with the main breaker, neutral bond and ground bar. | It is the grid-side boundary where neutral is bonded to earth and the grid-tie breaker lands. | NEC 230.70, 250.24, 705.12 |
| Grid-tie breaker | The breaker that connects the inverter AC output to the main panel busbar. | Its rating and the main breaker must satisfy the busbar backfeed rule. | NEC 705.12, 705.30 |
| Grid-tied vs off-grid | Grid-tied systems run in parallel with the utility; off-grid systems form their own island with no utility. | The same hardware follows different rules: anti-islanding and PCC grid-tied, voltage and frequency forming off-grid. | NEC 705, 710; IEEE 1547 |
| Commitment (mode commitment) | An explicit decision to switch the microgrid between grid-tied and islanded operation. | Accidental or half-made islanding is a fault; the player confirms the change and the game checks the PCC state. | NEC Article 702; IEEE 1547 |
| BMS (battery management system) | Electronics that monitor cell voltage and temperature and open the battery contactor on fault or over-discharge. | It is the battery's last line of protection; a breaker sized above the BMS limit may never trip first. | NEC 706; IEC 62619 |
| State of charge (SoC) | The percentage of a battery's usable capacity currently stored. | Available energy and snow-melt time come from SoC, which falls as loads draw current. | IEC 62619; battery datasheet |
| Depth of discharge (DoD) | The share of a battery's capacity that has been used (the complement of SoC at that point). | Limiting DoD protects cycle life, so usable energy is less than nameplate kWh. | IEC 62619; battery datasheet |
| C-rate | Charge or discharge current divided by capacity in Ah (0.5C on a 100 Ah battery = 50 A). | It turns "100 Ah" into a current limit for the breaker and battery cable. | IEC 62619; battery datasheet |
| Kilowatt-hour (kWh) | Energy unit: one kilowatt delivered or consumed for one hour. | Battery capacity (4.8 kWh) and snow-melt energy are counted in kWh, while wires are sized in amperes. | IEC 80000-5 |
| MPPT (maximum power point tracking) | The inverter control that adjusts string voltage to extract the most power from the panels. | A string's Vmp must sit inside the inverter's MPPT window or output drops, or stops. | IEC 62548; inverter datasheet |
| Voc (open-circuit voltage) | The voltage across a PV panel with no load connected. | It rises in cold weather, so cold-corrected Voc must stay below the inverter's maximum input voltage. | NEC 690.7; IEC 60904 |
| Vmp (voltage at maximum power) | The panel or string voltage at which it produces its rated maximum power. | Three panels in series give 3 x Vmp = 93 V, which must match the inverter input window. | IEC 60904; IEC 62548 |
| Isc (short-circuit current) | The current a PV panel delivers into a short circuit at test irradiance. | It sets the maximum circuit current (Isc x 1.25) used to size string wire and OCPD. | NEC 690.8(A)(1); IEC 60904 |
| Imp (current at maximum power) | The current a PV panel delivers at its maximum power point. | Series wiring keeps Imp at one panel's value (12.9 A), so wire and connector current do not triple. | IEC 60904; IEC 62548 |
| Inverter input window (MPPT range) | The DC voltage range in which an inverter's solar input can track power, between start-up and maximum. | A string's hot Vmp (81.6 V) to cold Voc (121.5 V) must sit inside 60-450 V, below 500 V max. | NEC 690.7; IEC 62548; inverter datasheet |
| Charge controller | The power electronics that regulate charging from PV to the battery (inside a hybrid inverter). | It keeps battery voltage within limits and coordinates PV input with battery charge current. | IEC 62548; NEC 706 |
| Parallel wiring | Connecting components side by side so currents add and voltage stays the same. | Parallel strings raise current, changing wire, OCPD and connector ratings; the game uses one string. | NEC 690.8; IEC 62548 |
| Combiner box | An enclosure where several PV strings are paralleled and each string is fused or switched. | String OCPD matters there because parallel strings can backfeed a faulted string. | NEC 690.9; IEC 62548 |
| PV cable coupler | A polarized, lockable DC connector pair used to join PV module leads and string cable. | It is only for PV DC; using one on AC or battery circuits is a fault, and polarity must match. | NEC 690.33; IEC 62852 |
| PV wire | A sunlight-resistant, wet-rated, 90 degC single-conductor cable used for PV DC circuits. | Its 90 degC rating gives 40 A on 10 AWG, but 75 degC terminals reduce the game's usable ampacity to 35 A. | UL 4703; IEC 62930; NEC 690.31 |
| Bonding | Electrically joining metal parts so they stay at the same potential during a fault. | Module frames, rails, enclosures and the battery rack must be bonded to the EGC path. | NEC 250.4, 690.43 |
| Equipment grounding conductor (EGC) | The green, bare or green-yellow wire that bonds metal parts back to the source and earth. | It carries fault current only, never load current; a missing PE path means a fault can energize metal. | NEC 250.118, 250.122 |
| Grounding electrode | The rod, plate or concrete-encased conductor that connects the electrical system to the earth. | It is the earth end of the fault path at the service; the game shows PE as a symbol, not a simulated rod. | NEC 250.50, 250.52 |
| Grounded conductor (neutral) | The current-carrying conductor connected to earth at the service (white or gray in NEC wiring). | It returns normal current, unlike the EGC; confusing the two is a shock hazard. | NEC 100, 200.6, 250.24 |
| Line conductor (L / hot) | The ungrounded current-carrying conductor that brings AC power to a load. | It must be switched by the breaker and kept in its own connector port, separate from neutral and PE. | NEC 200.7, 210.5(C) |
| Colour code | The standard colour used to identify conductor roles, such as white for neutral or green-yellow for PE. | Colour is a secondary check; the real rule is that each role has its own conductor and port. | NEC 200.6, 250.119; IEC 60445 |
| Strain relief | A clamp or gland that takes mechanical pull off the conductor terminations. | Without it, a pulled cable can loosen a lever clamp, raise resistance and overheat the joint. | NEC 314.17, 300.15; IEC 62548 |
| Strip length | The length of insulation removed from a conductor end before it enters a connector. | A lever connector needs 12-14 mm (6 mm2 class) or 11-12 mm (4 mm2 class); too short misses the clamp, too long leaves copper exposed. | IEC 60998; UL 486C; connector datasheet |
| Torque | The tightening force specified for screw terminals, measured with a torque tool. | NEC 110.14(D) requires terminals tightened to the listed torque; under-torqued lugs heat up and burn. | NEC 110.14(D), 110.3(B) |
| Listing (listed equipment) | Independent certification that equipment meets a safety standard, such as UL or ENEC. | Code compliance depends on listed equipment and its instructions; unlisted parts void the basis of the design. | NEC 110.2, 110.3(B); IEC 62548 |
| Feeder | The conductors between a supply or panel and a downstream panel or microgrid node. | Feeder current is the sum of downstream loads, so a 3-house feeder (37.5 A) is too big for a 30 A lever connector. | NEC Article 100, 215 |

## 6. Microgrid data and control layer

Microgrids use **two separate networks**: power conductors that carry load current, and a low-voltage data/control layer that carries measurements, status, limits and commands. Data links never substitute for power wiring.

- **Why data is needed:** a microgrid controller needs live power, voltage, frequency, battery state of charge and current limits to decide when to charge, curtail a load, close a relay or island the grid. Inverters need battery BMS limits so they stay inside the battery's safe charge/discharge current and temperature.
- **Ethernet (IEEE 802.3, RJ45):** common at the controller/gateway/IT level, linking a controller to inverters, smart meters, gateways and smart relays. An Ethernet cable carries digital signals and very low power; Power over Ethernet (IEEE 802.3af/at/bt) can run small network devices only, not household AC or DC loads.
- **RS-485 (TIA/EIA-485) with Modbus RTU:** a low-voltage serial field bus common between hybrid inverters, controllers and smart meters. Modbus registers report power, voltage, frequency and setpoints; SunSpec Modbus defines common DER/inverter register maps.
- **CAN (ISO 11898):** a low-voltage field bus widely used between a battery management system (BMS) and inverter, reporting state of charge, pack voltage, temperature, charge/discharge current limits and contactor state.
- **Isolation and separation:** data cables are low-voltage/isolated from mains, use their own jacks/terminals and must never land on AC/DC power terminals or lever connectors. In the game, data links are a state/teaching model, not a protocol simulator; no actual Ethernet/Modbus/CAN frames or timing are simulated.
- **Representative telemetry in the game:** main `microgrid` shows `PV 3.6 kW · Load 3 x 1.5 kW · Grid export 3.6 kW · Battery 78% · 50 A charge limit · 60.0 Hz`; `deep_microgrid` shows the outage case `Grid 0 W (outage) · Battery 82% · Islanded 60.0 Hz`. These are representative values consistent with the 3-panel/1.5 kW house model, not measured field data.

## 7. What we simplify

- **Rules, not circuit simulation.** The core checks connectivity, polarity, voltage class, port count, connector current, ampacity, the 125% continuous rule and breaker coordination. It does not compute voltage drop, impedance, fault current, arc flash, or power flow transients.
- **No installation derating.** No conduit or raceway fill, no bundling or ambient temperature correction, no 60/75/90 degC terminal choice beyond the stated 75 degC assumption, no thermal model of wires, connectors or breakers. Temperature coefficients are used for the cold/hot string checks only; temperature is not simulated.
- **No permit or inspection workflow.** NEC 705.12 busbar rules, 120% rule, 690.12 rapid shutdown, equipment listings, torque and strain relief are documented and may appear as tips, but are not enforced by the core.
- **Single-phase only.** 120/240 V split-phase, 60 Hz, no three-phase, no 50 Hz mode.
- **One string per house.** Three identical panels in series; no parallel strings, mismatch, shading, bypass diodes or optimizers.
- **Battery is an energy bucket.** 48 V class, 4.8 kWh, fixed charge/discharge limits; no cell-level BMS model, no SoC/DoD curve, no thermal limits.
- **Grounding is a continuity rule.** PE must be present and closed, and is never shared with line or neutral; earth resistance, electrode type and the neutral-ground bond are explained but not simulated.
- **Islanding is a state rule.** Explicit open PCC / transfer switch commitment; no timed relay detection, grid voltage or frequency ride-through.
- **Connector checks are per conductor.** The core compares each conductor's current to the connector rating without summing parallel source currents, and does not apply the 125% margin to the connector. The battery circuit (30 A) is routed through a 30 A lever connector for teaching symmetry; a real install lands battery cables on breaker and inverter terminals or uses a higher-rated connector.
- **Cable work is simplified.** A wrapped cable routes as one drag; no bend radius, gland, strain relief, strip quality or torque check.
- **Data extras.** The 240 V heater, 4 AWG and 2 AWG battery cables and 8 AWG AC feeder wires exist for comparison and deep-mode diagnostics; the main path uses the 120 V heater, 8 AWG battery cable and 12 AWG AC.
- **Data layer is not protocol simulation.** Ethernet, RS-485/Modbus and CAN are represented by media ID, tag, port and route rules. No IP addressing, Modbus registers, CAN arbitration, bandwidth, latency, cybersecurity or actual device configuration are simulated; telemetry is fixed representative copy.

## 8. Sources

1. NFPA 70, National Electrical Code 2023 (NEC), Articles 100, 110, 210, 240, 250, 310, 408, 690, 702, 705, 706, 710. Accessed via the public excerpts and summaries below.
2. ICC Digital Codes, 2021 International Solar Energy Provisions (NEC Article 690 excerpts): 690.9 Overcurrent Protection - https://codes.iccsafe.org/s/ISEP2021P1/national-electrical-code-nec-solar-provisions/ISEP2021P1-NEC-Sec690.9 and 690.31 Wiring Methods - https://codes.iccsafe.org/s/ISEP2021P1/national-electrical-code-nec-solar-provisions/ISEP2021P1-NEC-Sec690.31
3. Mike Holt, "Solar, Part 2, based on the 2023 NEC" - https://www.mikeholt.com/newsletters.php?action=display&letterID=2809
4. ExpertCE, "Sizing PV Conductors and OCPD per NEC Article 690" - https://expertce.com/learn-articles/sizing-pv-conductors-ocpd-nec-690/
5. AltEnergyMag, "NEC 2023 Changes to Sections 690, 691, 692, 694, 705, 710 and 790" - https://www.altenergymag.com/article/2021/06/nec-2023-changes-to-sections-690-691-692-694-705-710-and-790/35241
6. Mike Holt, "Understanding 2020 NEC Requirements for Bonding and Grounding" (Table 250.122) - https://www.mikeholt.com/files/PDF/20_BG_250.122.pdf
7. WireSizing, "NEC Table 250.122 - Equipment Ground Wire Size" - https://wiresizing.com/nec/table-250-122/
8. WireRef, "Wire Ampacity Chart: NEC 2023 Table 310.16 (All Gauges)" - https://wireref.com/ampacity/
9. Faraday, "NEC Table 310.16 Wire Ampacity Chart" - https://faradaycrew.com/resources/nec-ampacity-table-310-16
10. EEPower, "National Electrical Code Basics: Sizing and Protecting Branch-circuit Conductors" - https://eepower.com/technical-articles/national-electrical-code-basics-sizing-and-protecting-branch-circuit-conductors/
11. JCR Productions, "Continuous Loads and the NEC 125% Rule" - https://www.jcrproductions.com/blogs/news/continuous-load-125-percent-rule-nec
12. Electrical Technology, "Electrical Wiring Color Codes for AC and DC - NEC and IEC" - https://www.electricaltechnology.org/2020/07/electrical-wiring-color-codes-nec-iec.html
13. IEC 60445:2021, "Basic and safety principles for man-machine interface, marking and identification - Identification of equipment terminals, conductor terminations and conductors" (public sample: AC brown/blue/green-yellow; DC line red positive, white negative) - https://cdn.standards.iteh.ai/samples/104151/245002a9257645fdbc639f87ad465f14/IEC-60445-2021.pdf
14. IEC 62548-1:2023, "Photovoltaic (PV) arrays - Design requirements" (public preview) - https://cdn.standards.iteh.ai/samples/102730/49931c968ef142498bc4475eb9858050/IEC-62548-1-2023.pdf
15. IEC 60364-7-712:2017 (PV power supply systems) and IEC 60364-5-52:2009 (wiring systems, current-carrying capacity) - IEC webstore, https://webstore.iec.ch
16. Public lever-connector datasheet, compact 4 mm2 class: 24-12 AWG, strip 11-12 mm, IEC 60998 32 A / 450 V, UL 486C 20 A / 600 V - https://www.farnell.com/datasheets/3771205.pdf and installation instructions - https://www.farnell.com/datasheets/3771208.pdf
17. Public lever-connector datasheet, 6 mm2 class 5-conductor: 20-10 AWG, strip 12-14 mm, EN 60664 41 A / 450 V, UL 486C 30 A / 600 V - https://www.farnell.com/datasheets/3283107.pdf and https://docs.rs-online.com/c72b/A700000009976777.pdf
18. PVEducation (Honsberg and Bowden), "IV Curve" - Vmp, Imp, Voc, Isc and maximum power point - https://www.pveducation.org/pvcdrom/solar-cell-operation/iv-curve
19. EC&M, "NEC Requirements for Emergency and Standby Systems" (NEC Article 702 transfer equipment) - https://www.ecmweb.com/national-electrical-code/code-basics/article/55285564/nec-requirements-for-emergency-and-standby-systems
20. Seattle City Light, "Distributed Energy Resources Interconnection Handbook" (IEEE 1547-2018, UL 1741 SB) - https://web8.seattle.gov/city-light-engineering-standards/Home/GetPDF?libId=DIHhandbook&searchForfileName=2026+DER+IH+FINAL+WITH+COVER+cmpr.pdf
21. Mayfield Renewables, "Code Corner: 2020 NEC 705.12(B)(3)(1) and (2)" (120% busbar rule) - https://www.mayfield.energy/technical-articles/code-corner-2020-nec-705-12b31-and-2/
22. Standards cited by number: UL 1741 (inverters and interconnection equipment), IEEE 1547-2018 (DER interconnection and islanding), UL 486C (splicing wire connectors), IEC 60998 (connecting devices), IEC 60664 (insulation coordination), IEC 62852 (PV DC connectors), IEC 62930 and UL 4703 (PV wire), IEC 62619 (lithium battery safety), IEC 60904 (PV I-V measurement), UL 1973 (stationary battery safety).
23. IEEE 802.3 Ethernet and IEEE 802.3af/at/bt Power over Ethernet (limited power to network devices, not household loads) - IEEE 802 standards, https://standards.ieee.org/ieee/802.3/
24. Modbus Organization, "Modbus Application Protocol Specification" and "Modbus over Serial Line" (RTU/RS-485) - https://modbus.org/specs.php
25. SunSpec Alliance, "SunSpec Modbus" DER/inverter/meter information models - https://sunspec.org/sunspec-modbus/
26. TIA/EIA-485 electrical characteristics and ISO 11898 CAN bus (battery BMS/inverter communication) - public summaries at https://www.ti.com/lit/an/slla070d/slla070d.pdf and https://www.iso.org/standard/63648.html
27. IEEE 1547-2018 and UL 1741 SB interconnection/anti-islanding requirements for inverter communication and grid support functions (also source 20 above).
