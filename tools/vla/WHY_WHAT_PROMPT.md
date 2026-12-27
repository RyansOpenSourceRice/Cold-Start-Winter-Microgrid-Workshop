# WHY/WHAT gap prompt for a separate VLA evaluation

This prompt belongs to a separate VLA evaluation action, not CI/CD E2E testing.
Give the VLA agent (or human reviewer) the exported build, the action screenshots
in `artifacts/browser-e2e/`, and `artifacts/browser-e2e/browser-e2e-summary.json`
from a passing browser interaction E2E run. Ask the reviewer to play or observe
without assuming the scripted runner's coordinates reveal understanding.

## Questions

For each level and step, answer from the player's point of view:

1. **WHAT:** What is the next action, which exact object/port/conductor does it
   involve, and what evidence in the screen tells you so? Where did you have to
   guess? Name missing or ambiguous labels, highlights, instructions, feedback
   or affordances.
2. **WHY:** Why does this step exist electrically or for safety (polarity, series
   string, gauge/ampacity, breaker coordination, grounding, isolation,
   islanding, transfer switch)? Could you explain the reason from what the game
   shows? If not, what why-gap is missing?
3. **TERMS:** Which technical names or printed ratings were unclear before a
   tooltip or glossary lookup? Which tooltip/glossary entry would you need?
4. **ERROR RECOVERY:** After an error or rejected choice, do you know why it was
   rejected and what to do differently? Does the feedback explain the what or
   only say no?
5. **TRANSFER:** What would you still not know how to do on a real bench even
   after finishing the level? Do not claim physical skill from screen actions;
   use `REAL_WORLD_PROMPT.md` for the real-world emulation answer.

## Record

Write findings as a short report with categories `WHY gap`, `WHAT gap`,
`terminology gap`, `feedback gap`, `missing affordance` and `safety framing`.
Link the screenshots/screens that show each gap. Functional runtime failures
belong in CI E2E and should be fixed there; they are not VLA findings. A VLA
evaluation is not a merge gate, so record its findings as follow-up teaching/UX
work with owner and evidence.
