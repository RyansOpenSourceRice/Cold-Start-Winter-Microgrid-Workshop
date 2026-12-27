# Art Direction: Cold Start: Winter Microgrid Workshop

Source of truth for the visual and interaction polish of the 720 x 1280 portrait browser game. It aligns with the current shell: `game/scripts/Main.gd` (title column, 56 px title, 92 px buttons, modal `Rect(40, 220, 640, 840)`, four explained settings), `game/scripts/snowfield.gd` (code-drawn night sky, moon, hills, static snowflakes), `DESIGN.md`, `SPECIFICATION.md` and the 20 starter entries in `game/autoload/Glossary.gd`. Direction: a calm winter-night workshop instrument panel. Navy surfaces, ice-blue lines, snow-white snow and one warm lamp; yellow is reserved for "this is the next target".

## 1. Visual language

### Palette
| Token | Hex | Use |
| --- | --- | --- |
| `night` | `#0b1220` | App background, wire shadows, text on yellow (matches current bg `0.043, 0.071, 0.118`) |
| `panel` | `#142033` | HUD, instruction card, bottom bar, cards |
| `panel_raised` | `#1b2c45` | Buttons, tooltips, rows, hovered surfaces |
| `hairline` | `#34557a` | 2–3 px borders, dividers, disabled fill |
| `ice` | `#9fc4e6` | Secondary text, icons, focus ring, test port, progress fill |
| `snow` | `#e7f0f9` | Primary text, neutral wire, snow cover |
| `muted` | `#8caed1` | Captions on `panel` (lowest allowed secondary text, about 7:1) |
| `lamp` | `#f7c948` | Next-target outline and primary CTA only; about 11.9:1 with `#141a24` text |
| `error_amber` | `#e0a03a` | Error icon and error bar only (about 5.7:1 on `error_slate`) |
| `error_slate` | `#263243` | Error callout surface; error text is always `snow` |
| `lever_amber` | `#e8a13c` | Physical lever insulator only, never a status color |
| `charcoal` | `#2b3442` | Connector body, bevel `#3d4a5c`, outline `#111824` |
| `copper` | `#c98a55` | PE conductor, with green band `#4f9b62` |

- **Red is not a UI color.** `#c8403a` appears only as PV+/BAT+ insulation on the workshop canvas, as required for wiring realism. It never appears in buttons, headings, HUD, errors, tooltips or results; red remains reserved for "enemy" in gameplay surfaces.
- **Amber errors always ship with shape and words:** warning triangle icon, snow text, `error_slate` surface, amber left bar and a glossary chip. `lever_amber` is a physical part, so it never signals error or success.
- **Yellow means "act here":** only the next-target outline plus the primary CTA on title, phase intro and results. Never decoration, never a success tint (use a lit lamp disc and check icon for success).

### Typography (720-wide portrait)
| Role | Size / line height | Weight | Use |
| --- | --- | --- | --- |
| Title | 56 / 62 | Bold | Title screen (`TitleLabel` is already 56) |
| Overline | 22 / 28, tracking +1 | Semibold | "WINTER MICROGRID WORKSHOP", phase labels |
| Screen heading | 36 / 42 | Bold | Phase intro/outro, Settings, Glossary, Results |
| Subheading | 32 / 38 | Semibold | Modal section titles, panel name |
| Value | 28–34 / 36 | Bold | HUD values, stat tiles, modal heading (existing 34) |
| Body | 24 / 31.5 (22 / 29 small) | Regular | Instruction sentence, modal text, glossary definition |
| Caption | 19 / 25 | Regular | Tooltip "why", settings explanations, HUD labels (minimum 18) |
| Tag | 18 / 22 | Semibold | Wire role tags (PV+, PV-, L, N, PE), port numbers |
| Button | 26–30 / 34 | Semibold | Existing buttons are 30; bottom bar 24 |

- Overpass is the planned UI font and Atkinson Hyperlegible the planned accessibility option (both SIL OFL, license text bundled when added). v0.1.0 uses Godot's default font; keep sizes in theme overrides so the swap is one theme change.
- No text below 18 px at 720 wide. Body column width is 552 px (about 44 characters at 24 px); copy is validated to fit two lines.

### Spacing, radii, strokes
- 4 px base unit. Gutters 16, 20, 24 px; screen side margin 20 px (cards and bar use 16 px so the 8 px highlight inflation stays on screen).
- Radii: 8 px tags/chips, 12 px small controls, 16 px component bodies and tooltips, 20 px cards/modals, pill for toggles and stat chips.
- Strokes: 2 px dividers, 3 px card borders, 3 px focus ring (`ice`, 4 px on dark), 4–6 px attention outline.

## 2. Screen map (720 x 1280)

### Vertical stack
| Region | Rect (x, y, w, h) | Notes |
| --- | --- | --- |
| Phase HUD | `(0, 0, 720, 112)` | Top 24 px is safe padding; nothing above y = 24 |
| Workshop canvas | `(0, 112, 720, 780)` | Only wiring surface; content keep-out `(24, 136, 672, 732)`, leaving 24 px for highlight overhang |
| Instruction card | `(16, 900, 688, 140)` | Always visible, never covered except by a modal/drawer; error replaces the target row |
| Bottom bar | `(16, 1052, 688, 144)` | Three 208 x 88 buttons |
| Bottom safe strip | `(0, 1200, 720, 80)` | Backdrop only; no critical content, text or buttons |

### HUD internals (`(0, 0, 720, 112)`, fill `panel`, 2 px bottom hairline)
- Phase name `Rect(20, 26, 380, 32)`: "Phase 1 of 3 · First Light" at 26 px.
- Phase pips `Rect(408, 32, 84, 20)`: three 12 px dots at x = 408, 444, 480; done = `lamp`, active = `ice`, future = `hairline`.
- Timer pill `Rect(576, 24, 124, 36)`: caption 22, right-aligned "02:14"; pauses when the game is paused.
- Power chip `Rect(20, 64, 264, 36)`: caption "Power now" 18 + value "0 W" 22 bold, left-aligned.
- Melt chip `Rect(296, 64, 404, 36)`: "Snow melt 0%" left; track `Rect(528, 78, 160, 8)`, radius 4, fill `ice` by fraction; percent right-aligned at x = 688.

### Instruction card internals (`(16, 900, 688, 140)`, fill `panel`, 3 px `hairline`, radius 20)
- Instruction text `Rect(32, 910, 552, 78)`: body 24, max two lines (two lines at 115% = 72 px, fits).
- Target row `Rect(32, 992, 552, 36)`: caption 19 "Next: lever connector L1" with a 12 px `lamp` dot (22 px at 115%, fits).
- "Why?" button hit rect `Rect(596, 922, 88, 88)`: 32 px info icon and "Why?" caption; whole 88 x 88 taps the tooltip.
- Error state: the target row is replaced by a 28 px amber warning icon + snow text (max two lines up to the icon column) and an ice glossary chip; instruction sentence and Why? button stay in place.

### Bottom bar internals (`(16, 1052, 688, 144)`, fill `panel`, 3 px `hairline`, radius 20)
- Buttons at `Rect(32, 1080, 208, 88)`, `Rect(256, 1080, 208, 88)`, `Rect(480, 1080, 208, 88)`: Glossary, Settings, Pause (mid-phase) or Restart (while paused/finished). Icon 28 px + label 24 px, `panel_raised`, radius 12, 3 px `hairline`; focus ring 3 px `ice`.
- Pause opens a sheet over the canvas only: Resume, Restart phase, Settings, Quit to title, each row 88 px tall, primary Resume in `lamp`.

### Workshop layout: Phase 1 — First Light (content keep-out `(24, 136, 672, 732)`)
| Element | Rect / point | Notes |
| --- | --- | --- |
| Solar panel P1 | `(72, 156, 240, 280)` | Panel snow cap `(72, 148, 240, 28)` at 100% cover |
| Panel lead exits | `(160, 436)` PV+, `(224, 436)` PV- | 88 px grab circles (radius 44) |
| 2-port lever connector L+ | `(280, 496, 168, 112)` | Joins panel PV+ to wall PV+ pigtail; ports on bottom edge |
| 2-port lever connector L- | `(280, 640, 168, 112)` | Joins panel PV- to wall PV- pigtail |
| Wall circuit box W1 | `(520, 496, 144, 256)` | Pigtails exit left at y = 552 and y = 696; lamp disc in lower half at (592, 680) |
| Snow drift zone S1 | `(56, 776, 608, 92)` | Cover height = 92 px x remaining cover; thawed ground at 0% |
| Info hotspots | 88 x 88 at the top-right of P1, L+, L-, W1 | Same tooltip as long-press; never overlap a port or lever |

Wires route in the gaps: P1 bottom (y = 436) to L+/L- bottom ports via 20 px-radius elbows; L+ ports are at local x = 56/112 on the connector bottom edge (global x = 336 and 392, y = 608), L- ports at the same x with y = 752; wall pigtails bend from (520, 552) and (520, 696) to the right ports.

### Workshop layout: Phase 2 — House Backup slots (teach one house)
- Panel row: three panels 184 x 216 at x = 36, 268, 500, y = 156 (snow caps 22 px); lead exits at each panel bottom center.
- Plant row (y = 416..648): hybrid inverter `(36, 416, 200, 232)`, 5-port lever connector L1 `(276, 456, 168, 152)`, battery `(484, 416, 200, 232)`.
- Load row (y = 684..812): AC load panel `(36, 684, 300, 128)`, heater `(384, 684, 300, 128)` (house roof snow cap 24 px on top edge).
- Snow drift zone `(56, 824, 608, 44)`; all other free space is wiring gutter (minimum 32 px between neighbors, 40 px before a connector).

### Workshop layout: Phase 3 — Microgrid (teach one backbone, replicate 3 x 3)
- House cards 184 x 180 at x = 36, 268, 500 and y = 156, 360, 564 (24 px gaps; last row ends at 744). Each row is one microgrid of three houses; snow cap 24 px on each card.
- Row feeder bus `Rect(36, 758, 648, 28)` per row; grid symbol `Rect(36, 800, 120, 52)`; point-of-common-coupling / grid-tie chip `Rect(500, 800, 184, 52)`; y = 852 is the lowest component edge.
- Hand-wiring uses row 1 slots; replication animates rows 2–3 and the remaining grids with the same slots. Every interactive hit rect is at least 88 x 88 and may extend outside a glyph but never outside the keep-out.

### Other screens
- **Title** (existing `Main.gd`, keep): Snowfield `Rect(0, 0, 720, 1280)`; column x = 48..672, y = 64..1216; overline 22, title 56, tagline 24, spacers 56/72, three buttons 92 px tall full width radius 18, version/disclaimer caption 18 above y = 1216. Add one "Deep Wiring" button of the same 92 px style between Start and Settings once deep modes exist. Start is the only `lamp` fill (`#141a24` text). Nothing new below y = 1200.
- **Settings / About & Legal modal**: keep `Rect(40, 220, 640, 840)`, fill `panel`, 3 px `ice`-at-45% border, radius 20, 24 px padding, scrolling body. Heading 34; toggle row min height 88; title 24; explanation caption 19 `muted` (1–2 sentences); Close button 88 px tall (`Rect` full inner width) always reachable at the bottom.
- **Glossary drawer**: bottom sheet `Rect(0, 168, 720, 1032)` (ends at y = 1200, above the safe strip), fill `panel`, top radius 24, grabber at y = 180; heading 34 and Close hit 88 x 88 at top-right; search field `Rect(24, 268, 672, 88)` radius 12; list from y = 372 to 1180. Each row: term 24 bold, definition 22, why 19 `ice` prefixed "Why it matters: "; tap to expand; entries come from `Glossary.all_entries()`.
- **Phase intro**: canvas-only scrim `Rect(0, 112, 720, 780)` in `night` at 72% alpha; card `Rect(48, 208, 624, 588)`, fill `panel`, radius 20, padding 28. Contents: "PHASE 1 OF 3" caption 19 `ice`; heading 36; 2-sentence goal body 24; three "You will" lines 22; one primary button `Rect(76, 676, 568, 88)` in `lamp`. Dismiss on Continue only (no accidental skip).
- **Phase outro**: same card rect and type; heading "Phase 1 complete" 36; one takeaway sentence 24; stat line 22 ("Power now 180 W · Snow melt 12% · 01:04"); primary "Start Phase 2" `Rect(76, 572, 568, 88)` and ghost "Review wiring" `Rect(76, 672, 568, 88)`.
- **Deep Wiring menu**: full screen over Snowfield `Rect(0, 0, 720, 1280)`; heading 36 at y = 96; caption 19 "Four optional deep dives, 2–4 minutes each" at y = 144. Four cards `Rect(32, 208 + i*156, 656, 140)` (y = 208, 364, 520, 676): 72 px emblem at left, title 30, one-sentence caption 19, duration badge with clock icon. Back button `Rect(32, 1080, 656, 88)`.
- **Results**: full screen over Snowfield; heading 36 "Microgrid online" at y = 96; subcaption 22; 2 x 2 stat tiles `Rect(32, 240, 316, 148)` / `Rect(372, 240, 316, 148)` and y = 404 (power delivered W, snow melted %, time, safe splices) with value 34 and caption 19; payoff illustration (lit lamp + thawed drift) y = 580..920; primary "Play again" `Rect(32, 960, 656, 88)` `lamp`; ghost "Deep Wiring" `Rect(32, 1068, 656, 88)`; disclaimer caption 18 at y = 1172 (above the safe strip).

## 3. Component and wire visual specs

### Solar panel (code-drawn in `_draw`, no texture)
- Full size 240 x 280; phase 2/3 slots scale to 184 x 216 (0.77). Frame 10 px `#a8b7c8` radius 12; glass `#12294a`; 6 x 7 cell grid (about 38 x 36 px cells), fill `#17335c` with every other row 2% lighter; 2 px grid lines `#2c4a70`; 1 px snow highlight on the top-left frame. No logos, text or brand styling.
- Snow cap: `snow` rounded band on the top edge, depth = 28 px x remaining cover (22 px in phase 2/3), bottom corners radius 12, underside shade `#c7d9ec` 3 px. At 0% cover the cap is gone.
- Two lead glands on the bottom edge: 16 px ring `ice`-at-40%, PV+ red, PV- black, each with an 88 px grab circle.

### Lever connector (2-port / 5-port, generic neutral hardware)
- Visuals are generated SVG hardware sprites (source generator committed): `game/assets/hardware/lever_2_open.svg`, `lever_2_closed.svg`, `lever_5_open.svg`, `lever_5_closed.svg`, produced by `python3 tools/art/generate_hardware_assets.py`. Sprites use logical viewBox `220 x 100` (2-port) and `240 x 68` (5-port) and are stretched into the existing connector rect, preserving port/mouth geometry.
- Shared look: charcoal polymer shell (`#2b3545` to `#1a2331`), 2.2 px `#0a1019` outline, side mounting clips, rounded bevel highlight, translucent inspection cover showing a copper busbar and two metal contact cages per port; hinged orange levers (`#f3b64e`/`#e39a32`/`#b87320` gradient) with pivot pin, grip ribs and clamp foot; wire-entry mouths with strip-gauge ticks; small corner screws and test slot. No brand ridges, logos or product marks. Godot overlays a dark backed caption with port count, rating and strip length, plus dynamic seated-conductor colours in the mouths.
- Open state: levers stand up and tilt outward (32 degrees bias across ports), exposing the contact cages; closed state: levers rotate down over their ports with the clamp foot pressing toward the conductor. The lever open/closed state is per connector and switches with the existing 140 ms seating animation and 0 ms reduced-motion path. Never blink the lever.
- Dynamic port mouths still sit at `rect.x + rect.w * (i+1)/(ports+1)` and `rect.y + rect.h - 12/15`, with mouth width `clamp((rect.w - 16) / ports * 0.62, 12, 30)`. Invisible hit rects and the 88 px top-right info hotspot remain unchanged; tap a connector to seat/open it and `Why?` opens the "Lever connector" glossary entry.

### Conductors
| Role | Color | Hex | Highlight / pattern | Typical gauge |
| --- | --- | --- | --- | --- |
| PV+ / BAT+ | Red insulation | `#c8403a` | 1.5 px inner highlight `#ff9a8f` at 40%, 2 px `night` shadow under the stroke | 10 AWG PV; battery per research table |
| PV- / BAT- | Black / dark gray | `#20242c` | 2 px top-edge highlight `#5a6474` + 1.5 px `ice` at 25% outer rim so it reads on navy | 10 AWG PV |
| L (AC line) | Black | `#1a1e26` | 2 px top-edge highlight `#66728a`; role tag "L" | 12 or 14 AWG |
| N (neutral) | Snow white | `#e7f0f9` | 2 px slate shadow `#52627a` under edge; role tag "N" | 12 or 14 AWG |
| PE | Bare copper with green bands | `#c98a55`, band `#4f9b62` every 96 px | 1.5 px highlight `#f0b37a`; role tag "PE" | 12 or 14 AWG |

- Gauge is stroke diameter in viewport pixels: 18 AWG 7, 14 AWG 9, 12 AWG 11, 10 AWG 13, 8 AWG 17, 6 AWG 20, 4 AWG 26, 2 AWG 32. Larger AWG number means thinner wire; 10 AWG is about 1.44x 14 AWG and 4 AWG about 2.9x 14 AWG. Minimum drawn wire is 7 px, round caps, elbows with 14 px radius.
- Draw order per wire: 2 px shadow offset +2 px in `night`, main stroke, then 1.5–2 px highlight offset -1.5 px. Dark wires always keep the highlight; never draw a black wire as a flat black line on navy.
- Selected or hovered wire gets an 8 px `ice` halo at 35% under the stroke and its role tag enlarges to the high-contrast pill. Wires never cross a connector body or the instruction card; route at least 20 px from bodies.

### Cable bundle / jacket
- One outer sheath `#34455c`, 3 px `#1a2638` outline, radius = half width; width = sum of inner conductor diameters + 4 px per conductor + 8 px (for example 3 x 12 AWG = 33 + 12 + 8 = 53 px). Lashing bands `#52627a` 8 px wide every 120 px (generic lashing, no yellow).
- At the last 48 px before a connector the sheath stops and inner conductors fan out with cubic bends to the port pitch. While dragging, only the sheathed bundle and a short end fan preview are drawn; the whole bundle is one drag object. Seating animates conductors one at a time at 90 ms each in port order, then closable levers close at 140 ms each; Enter (`skip`) or a tap completes immediately; reduced motion seats instantly with a 120 ms fade.

### Data layer visuals (microgrid and deep microgrid)
- Data is a separate low-voltage layer, never drawn as a power bundle: Ethernet `#35b6c9` with tag `ETH`, RS-485 `#6b8cff` with tag `RS-485`, CAN `#b07cff` with tag `CAN`. Each cable is a 4.6 px coloured line over a 9 px dark jacket line with a thin snow highlight, a small outlined plug at each end, and a dark pill tag at mid-span. Tags provide the textual cue; colour is never the only distinction.
- Ports draw as small dark pills (`ETH x2`, `ETH`, `RS-485`, `CAN`) on the controller, hybrid inverter, battery BMS, PCC smart meter, House 1 relay and transfer switch. A linked port gets a 3.2 px green status dot and full-colour outline; unlinked ports are muted. The data monitor is a dark `#0b1626` panel with a cyan border when online, `DATA ONLINE`/`DATA OFFLINE` status with a dot plus words, and the telemetry line; offline copy lists `n / total links`. It is non-interactive decor and never dimmed.
- Data band sits below the power layout (`board_size` 720 x 970 for the two microgrid levels); its hardware uses the same navy/ice palette and generic component shapes, with no red error colour.

### Attention highlight and error indicator
- Exactly one highlight: the next expected target. Draw a rounded rect around the visible target bounds inflated by 8 px (clamped to the canvas keep-out), stroke 5 px `lamp` `#f7c948`, radius = target radius + 6, no fill, no shadow.
- Pulse: alpha = 0.65 + 0.30 x sin(2 pi t / 2.0 - pi / 2), giving 0.35..0.95 over a 2.0 s period, one smooth cycle, no scale, no flash, no strobe. Implement as a dedicated `AttentionOutline` Control drawn once and animated with a Tween on `modulate:a` (or `queue_redraw` on that node only); never redraw the workshop every frame.
- Reduced motion (`Settings.reduced_motion`): steady stroke at alpha 0.85, no pulse; all other transitions are 120 ms fades or instant.
- Hit area is always at least 88 x 88 even when the outline hugs a smaller glyph; the outline follows the glyph, the hit rect is invisible.
- Error indicator: replaces the instruction card target row, or appears as a callout anchored 12 px from the offending port/lever. Surface `error_slate` `#263243`, radius 16, 3 px `error_amber` left bar, 28 px warning triangle icon, snow text 22, glossary term as an `ice` underlined chip that opens its tooltip. No red, no shake under reduced motion, no modal; the player can retry immediately.

### Snow, lamp and melting payoff
- Snow cover: `snow` rounded cap with `#c7d9ec` underside shade; depth = max depth x remaining cover fraction (panel 28 px, drift zone 92 px, house card 24 px); at 0% cover the cap is gone and the thawed ground shows `#2a3c52` with a 2 px `ice` rim. Cover fraction comes from the core snow state, never from animation.
- Lamp / first light: warm disc `#f7c948` radius 18 px with two static concentric rings (radius 28 at 35% alpha, radius 40 at 14% alpha) drawn as circles, plus the `lamp-glow.svg` sprite at low alpha; no runtime glow shader. Turning on is the payoff beat (140 ms fade) and is paired with "First light!" copy.
- Melting payoff (cosmetic only, never changes state): up to 24 drips (3–6 px `ice` circles, falling 40–80 px over 0.6 s, fading 0.4) and 6 four-point sparkles (10–16 px, snow tint) emitted at active melt zones. Seed per zone for repeatable screenshots; all omitted when reduced motion is on; drawn in one `_draw` layer above snow and below the HUD.

### Audio direction (v0.4.0)

- **Mood:** calm, warm, secular winter solstice - longest night, returning light, frost, melting snow, a quiet workshop and the first watt of power. No lyrics, vocals, speech, choir, bells, hymns, organ, chanting or religious references.
- **Music:** three instrumental tracks (`First Light Frost` 72 BPM C major felt piano/pad/mallet; `Longest Night Workshop` 68 BPM D dorian pad/plucked strings/low hum; `Returning Sun` 76 BPM F major harps/piano/pad/soft shaker). Gentle, minimal, no dramatic build or drop; edited to 78 s seamless loops and normalized around -20 LUFS. Play on the Music bus at -14 dB in fixed order with crossfades, never mixed louder than interface sounds or reading.
- **Sound effects:** short, dry, soft-transient interface cues on the SFX bus at -6 dB, normalized around -16 LUFS: `ui_open` airy whoosh; `ui_toggle` tactile detent; `ui_start` two-note mallet chime + tiny relay click; `ui_pick` cable/tool pickup tick; `ui_ok` lever/latch snap + warm confirmation; `ui_error` muted low double-thud (never buzzer/alarm/red); `ui_complete` rising three-note mallet chime with snow shimmer. Cues use the amber/slate non-alarming error convention even in sound.
- **Control:** Settings -> Sound is the single mute/pause control for music and SFX (voice bus reserved but unused); default on. No random music selection or time-of-day audio changes. Audio provenance is in `tools/audio/audio_manifest.json`.

## 4. Interaction and copy conventions

- **Instruction sentence:** one imperative sentence starting with a verb, naming the part and role, at most 76 characters so it fits two lines at 24 px in 552 px (also at 115%). Examples: "Drag the red PV+ wire to the lever connector." / "Tap the lever to open port 1." / "Seat the PV- conductor in port 2." / "Close the lever to clamp the PV+ wire." / "Tap the breaker to start the heater." Avoid "simply", "just", "click here"; no brand names.
- **Instruction card order:** (1) next-move sentence; (2) target row "Next: <target name>"; (3) Why? button opens the tooltip for the sentence's key term (for example "Lever connector"). During a drag the sentence switches to the drop instruction ("Drop the PV+ wire on port 1.") and the outline moves to that port.
- **Tooltips:** open on tapping an info icon (88 x 88 hit) or long-pressing (400 ms) a component, wire tag, HUD stat or heading; keyboard focus + Enter/Space. Content is always three parts from `Glossary.gd`: term (24 bold), definition (22 snow), why (19 `ice`, prefixed "Why it matters: "). Card max width 400 px, fill `panel_raised`, 3 px `ice` border, radius 16, padding 16; place above the target or in the nearest canvas corner so the finger never covers it; one tooltip at a time; close on outside tap, Esc/cancel, or the 88 x 88 close button. Long-press uses the same 400 ms timer so it never conflicts with drag (drag starts only after 6 px of movement).
- **Error copy pattern:** "That won't conduct safely: <plain reason naming the glossary term>." plus one short fix sentence. Examples: "That won't conduct safely: reversed polarity on the PV string. Match PV+ to PV+." / "That won't conduct safely: the 14 AWG conductor is too thin for this load. Step up to 12 AWG or larger." / "That won't conduct safely: port 1 already holds a conductor. Use port 2." No blame, no exclamation mark.
- **Success copy:** short past tense, 6 words or fewer, with a check icon; payoff lines may exclaim once: "PV+ seated." / "Lever closed. It conducts." / "First light!" / "Phase 1 complete."
- **Settings copy pattern:** title + 1–2 sentence explanation of what changes and who benefits, exactly like the existing `_add_setting_toggle` texts in `Main.gd`; toggle rows 88 px; Close always present.
- **Jargon and numbers:** every technical name in instructions, labels, HUD, tooltips and errors resolves to `Glossary` (term, definition, why). Unknown values are stated as unknown, never guessed. Units take a space ("20 A", "230 V", "180 W"); gauge is written "10 AWG".
- **Input:** drag or tap-tap for wires (tap wire end, tap target port); tap or Enter completes seating animations; Esc closes overlays; R asks before restarting mid-phase. Disabled elements use `hairline` fill, `muted` text and a lock icon. Keyboard focus ring is 3 px `ice`, never yellow.

## 5. Asset list (original SVG; list and specs only, do not create yet)
All 14 assets live under `game/assets/` in folders `icons/`, `menu/` and `ui/`. Style: 2.5 px strokes, rounded joins, 24 or 48 viewBox, snow `#e7f0f9` fill/stroke tinted with `modulate` in Godot, no text, no gradients, no brand marks. All are original, in-repo, AI-assisted vector assets and must be disclosed on the itch.io page and the jam form; no icon packs or third-party art.

| File | Intrinsic size (viewBox) | Use |
| --- | --- | --- |
| `game/assets/icons/glossary.svg` | 48 x 48 (24) | Bottom bar Glossary, glossary drawer |
| `game/assets/icons/settings.svg` | 48 x 48 (24) | Bottom bar Settings, title Settings |
| `game/assets/icons/pause.svg` | 48 x 48 (24) | Bottom bar Pause (swapped with restart) |
| `game/assets/icons/restart.svg` | 48 x 48 (24) | Restart phase, Play again, paused sheet |
| `game/assets/icons/why.svg` | 48 x 48 (24) | Instruction card Why? icon, inline term info |
| `game/assets/icons/warning.svg` | 48 x 48 (24) | Error indicator, tinted `#e0a03a` |
| `game/assets/icons/check.svg` | 48 x 48 (24) | Success copy, done objective |
| `game/assets/icons/clock.svg` | 48 x 48 (24) | Timer pill, deep mode duration |
| `game/assets/icons/lock.svg` | 48 x 48 (24) | Locked deep mode (only if modes are gated) |
| `game/assets/menu/deep-solar.svg` | 96 x 96 (48) | Deep Wiring card: solar panel and string |
| `game/assets/menu/deep-heater.svg` | 96 x 96 (48) | Deep Wiring card: heater load circuit |
| `game/assets/menu/deep-house.svg` | 96 x 96 (48) | Deep Wiring card: house single-line |
| `game/assets/menu/deep-microgrid.svg` | 96 x 96 (48) | Deep Wiring card: microgrid and grid tie |
| `game/assets/ui/lamp-glow.svg` | 256 x 256 | Static radial lamp glow drawn at 40–200 px; avoids a runtime glow shader |

- Panels, wires, snow, breaker/inverter/battery/heater bodies and data-layer UI stay code-drawn in `_draw` so gauge thickness and melt depth remain parametric. Lever connectors now use the generated hardware sprites `game/assets/hardware/lever_2_open.svg`, `lever_2_closed.svg`, `lever_5_open.svg`, `lever_5_closed.svg` (generated by `tools/art/generate_hardware_assets.py`; outputs and Godot `.import` files committed); all other assets above remain code-drawn or listed in the table. Original SVGs and the generator are in-repo AI-assisted assets and must be disclosed on itch.io and the jam form. `lamp-glow.svg` is the only glow source.
- `game/icon.svg` stays the project icon and is unchanged. All SVGs are imported by Godot and loaded with `preload`; no runtime SVG parsing. Re-run the generator from the repository root after changing the lever look: `python3 tools/art/generate_hardware_assets.py`.

## 6. Accessibility and performance
- **Touch:** every target is at least 88 x 88 viewport px; wire-end grab radius is 44 px; ports and levers use invisible 88 x 88 hit rects; keep at least 16 px between distinct interactive targets; info hotspots never overlap a port or lever. Drag always has a tap-tap alternative.
- **Reduced motion:** steady highlight (alpha 0.85); lever/seat animations instant or 120 ms fade; no drips, sparkles or snow drift; state and timer logic unchanged.
- **High-contrast wire labels (`Settings.high_contrast_wires`):** role tag pills (PV+, PV-, BAT+, BAT-, L, N, PE) at 24 bold snow on `night` with a 3 px border, at both ends and mid-span; default mode uses 18 px caption tags with a 2 px border. Color is never the only cue: tags, patterns (PV- double highlight, N dotted top line, PE green bands), gauge in tooltip and optional end label ("10 AWG"), plus words in every error.
- **Colorblind notes:** check deuteranopia and protanopia; PV+ and PE are separated by "+" / "PE" text and bands, not red vs green alone; L and PV- are separated by tags and by highlight tone; error amber is paired with a triangle icon and slate panel; highlight yellow is paired with a shape outline and the target row.
- **Text scale 115%:** body 24 becomes 27.6, caption 19 becomes 21.9. Instruction text area (78 px) fits two lines at 115%; target row (36 px) fits one line at 115%; HUD chips (36 px) fit 22 px values; modal and glossary scroll; clamps at two lines, never overflow. Re-test every screen at 720 x 1280 and the 540 x 960 window override.
- **Mobile web safe areas:** top 24 px reserved (HUD text starts at y >= 24); bottom 80 px (y 1200..1280) has no critical content, text or buttons; cards use 16–20 px side margins. `canvas_items` + `keep` aspect keeps the 720 x 1280 design space stable; any extra padding from `DisplayServer.get_display_safe_area()` may only push content inward.
- **Performance (GL Compatibility, mobile web, single thread):** draw static workshop geometry in one or a few `_draw` Controls and cache `StyleBoxFlat`/`StyleBox` resources; animate only the highlight via `modulate` tween and the cosmetic layer via one `_draw` node (<= 24 items); no shaders, no glow/blur post-process, no BackBufferCopy, no 2D lights, no per-frame `queue_redraw` on the workshop; target <= 150 draw commands in the workshop; 8–12 points per wire polyline; integer-aligned rects.

## 7. Human playtest review checklist
Record pass/fail and timestamps in the playtest notes or GitHub issue; test on a phone in portrait and a desktop browser at 540 x 960.

**45-second hook**
- [ ] From tapping "Start the Workshop", the first successful move happens within 20 s and the first lamp light or snow melt is visible by 45 s.
- [ ] The yellow highlight is noticed without being explained; it pulses smoothly (about 2 s) and never strobes; Reduced motion makes it steady.
- [ ] The player understands the first move from the card sentence alone, with no external help.

**2-minute comprehension**
- [ ] By 2:00 the player can explain, unprompted: PV+ vs PV-, lever open vs closed, one conductor per port, and why polarity matters.
- [ ] Every technical word on screen opens a tooltip in two taps or one long-press, showing term + definition + why.
- [ ] The player finds the Glossary drawer and Settings without help and understands each setting's explanation.
- [ ] No error text or error surface is red; errors show the amber icon, slate surface, words and the glossary term.

**4–10 minute completion**
- [ ] Main path completes in 4–10 minutes total (target: Phase 1 <= 1.5 min, Phase 2 <= 3 min, Phase 3 <= 5 min); first light lands under 45 s.
- [ ] The full run is completable with tap-tap alone and with drag; seating animations skip on tap or Enter.
- [ ] Reduced motion, high-contrast wire labels, 115% text and Sound each work and hold for the session; no clipped text at 115%.
- [ ] High-contrast labels show PV+/PV-/L/N/PE tags; color is never the only wire cue; red appears only on PV+/BAT+ insulation.
- [ ] Nothing critical sits in the bottom 80 px; no touch target is under 88 x 88; nothing enters the canvas keep-out; the Web build holds 60 fps on the test phone (or the measured frame rate is recorded).
- [ ] No brand or product names are visible or found by repo search; "training aid, not electrical code" appears on title, About & Legal and Results; AI and original-asset disclosure is complete.
- [ ] Deep Wiring lists four modes with duration, one-sentence description and Back; Results shows power, snow melt %, time and a replay path.

## 8. Store and promo images

Every itch.io store and promo image is rendered from code in `tools/store/render_itch_assets.mjs`
using three real gameplay screenshots kept in `tools/store/sources/` and the palette above.
Run `node tools/store/render_itch_assets.mjs` (after `npm ci` and `npx playwright install chromium`
in `tools/ci`) to regenerate `artifacts/itch/`; `tools/store/README.md` lists sizes and placement.

| Image | Size | Palette notes |
| --- | --- | --- |
| Banner | 1920 x 600 | Night gradient `#0b1220` -> `#16283f`, title in snow/amber, tagline in frost `#cfe2f4`; includes the game title |
| Frost background | 1920 x 1080 | Light frost `#e9f2fa` -> `#dce8f3` -> `#f7fbff`, low-contrast panel grid and circuit traces `#7ba3c9`, snow drifts |
| Embedded background | 1920 x 1080 | Base `#0b1220` (same as Embed BG colour), faint grid and snow, vignette |
| Social media image | 1200 x 630 | Same night key art as the banner, compact layout |
| Favicon | 512 x 512 | Snowflake in snow white with an amber lever-connector port in the centre |
| Wide cover | 2520 x 1080 | Exactly 21:9, night key art with three phone screenshots |
| Logo | 1600 x 420, transparent | Horizontal lockup, dark `#0b1220` stroke around snow/amber/frost text so it reads on light and dark pages |

Store theme colours for the light frost page: BG `#dce8f3`, BG 2 `#f7fbff`, Text `#1b2a3d`
(or `#222222`), Link `#2b6cb0`, Embed BG `#0b1220`. Do not use the pale ice `#9fc4e6` for links
on white (contrast about 1.7:1).
