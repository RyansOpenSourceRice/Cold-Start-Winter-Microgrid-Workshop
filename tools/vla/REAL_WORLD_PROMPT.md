# Real-world reflection prompt for the VLA run

After a successful `tools/vla/run_vla.mjs` playthrough, ask the VLA agent (or the
agent reviewing its screenshots and `artifacts/vla/vla-summary.json`) these two
questions and record the answer in `docs/VLA_EMULATION_ASSESSMENT.md`:

1. Based on this playthrough, could you emulate this in the real world?
2. If not, what would be needed to gain the skill?

Give the agent the playthrough evidence: the 7 levels completed, the actions it
performed, the screenshots in `artifacts/vla/`, and the assertion summary. Ask
for a direct verdict, the gaps between game actions and physical work, and a
concrete skill-acquisition plan. Require it to state any safety limits and to
avoid claiming electrical-code compliance or a deployment that did not happen.
