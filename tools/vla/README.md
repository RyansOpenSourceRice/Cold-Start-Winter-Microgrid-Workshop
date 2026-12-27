# VLA evaluation: a separate action from CI/CD E2E

VLA evaluation is a separate, purposeful action, not a CI/CD E2E runtime test.
The two answer different questions:

- **CI/CD E2E (functional runtime gap):** "Does the game work?" Deterministic
  tests (`unit`, headless E2E, browser smoke, `tools/e2e/run_browser_e2e.mjs`)
  assert that clicks, drags, levels, units, states and results behave correctly.
- **VLA evaluation (WHY/WHAT gap):** "Does a perceiving-acting agent understand
  *why* a step exists and *what* it is being asked to do?" It looks for
  comprehension gaps: why a connector, breaker, isolator, polarization rule or
  islanding commitment matters; what the next physical or electrical move is;
  which terms, instructions, feedback, affordances or safety framing are
  missing or misleading.

A VLA evaluation is not a required CI gate and is not run by the `web-export` or
`publish-itch` jobs. Run it as a separate manual or model-driven action after a
browser interaction E2E pass, or against a live build. No API keys or external
model calls are part of CI. If the maintainer supplies an approved provider,
model and key for model-driven evaluation, keep that credential out of the
repository and out of CI logs.

## Inputs

Start from a passing browser interaction E2E run:

```sh
~/.local/bin/godot-std --headless --path game --export-release "Web" "$PWD/build/web/index.html"
node tools/e2e/run_browser_e2e.mjs build/web artifacts/browser-e2e
```

Use the action screenshots in `artifacts/browser-e2e/` and
`artifacts/browser-e2e/browser-e2e-summary.json`. The scripted runner is
functional test code, not a VLA policy; do not describe its coordinate playback
as model-driven vision-language-action skill.

## Prompts and recorded outcome

- `WHY_WHAT_PROMPT.md`: the separate VLA review for WHY and WHAT gaps
  (comprehension, terminology, instruction, motivation, feedback, missing
  affordance). Record findings as categorized WHY/WHAT gaps.
- `REAL_WORLD_PROMPT.md`: the real-world emulation question for the same
  evidence. The recorded v0.3.0 answer and v0.3.0 WHY/WHAT addendum are in
  `docs/VLA_EMULATION_ASSESSMENT.md`.

## Evaluation rule

Report only what the evaluation actually showed. Separate:
1. functional runtime findings (fix in CI E2E tests), from
2. WHY/WHAT comprehension or teaching gaps (fix in copy, instructions,
   feedback, tooltips, level design and human playtest), from
3. physical-world skill gaps (hardware, embodiment, demonstrations,
   verification and supervision; see `docs/VLA_EMULATION_ASSESSMENT.md`).
