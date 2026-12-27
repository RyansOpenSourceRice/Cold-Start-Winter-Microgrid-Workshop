# Real-world reflection prompt for the VLA evaluation

This is part of the separate VLA evaluation action (not CI/CD E2E testing). After
a successful `tools/e2e/run_browser_e2e.mjs` browser interaction E2E run, ask the
VLA agent (or the agent reviewing its screenshots and
`artifacts/browser-e2e/browser-e2e-summary.json`) these two questions and record
the answer in `docs/VLA_EMULATION_ASSESSMENT.md`:

1. Based on this playthrough, could you emulate this in the real world?
2. If not, what would be needed to gain the skill?

Give the agent the playthrough evidence: the 7 levels completed, the actions it
performed, the screenshots in `artifacts/browser-e2e/`, and the assertion
summary. The scripted runner that produced that evidence is functional browser
E2E code, not a trained VLA policy. Ask for a direct verdict, the gaps between
game actions and physical work, and a concrete skill-acquisition plan. Require
it to state any safety limits and to avoid claiming electrical-code compliance
or a deployment that did not happen.
