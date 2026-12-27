# Security Policy

## Reporting a vulnerability

Please report security problems privately through GitHub's **Report a vulnerability** (Security advisories) feature for this repository, or contact the maintainer through GitHub if advisories are unavailable. Do not open a public issue for a vulnerability.

We aim to acknowledge reports within 7 days and to resolve confirmed issues within 100 days.

## Scope

This repository contains a client-side Godot game with no server, accounts or personal data collection. Relevant issues include:

- Malicious changes to the build or release artifacts.
- Unexpected data exfiltration by the web build.
- Secrets accidentally committed to the repository.
- Unsafe instructions in the training content that could lead to real-world electrical hazards.

## AI use and disclosure

- Parts of this project are generated with AI assistance (code, tests, copy and vector art). AI use is disclosed on the itch.io page and jam submission form.
- No API keys, tokens or credentials belong in this repository. Report any leaked secret privately; do not copy it.
- Automated checks include Gitleaks (pre-commit), Codespell and OpenGrep (static analysis) in CI.
- A vision or language model is not used by the game at runtime. Any model-assisted test runner is development-only and reads its key from a CI secret.

## Supported versions

The latest release on `main` and the current itch.io build are supported. Older jam snapshot builds are frozen and not patched.
