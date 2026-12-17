# Development roadmap

Published baseline: [v0.2.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.2.0), commit `5f9def36a1739a63a0acf18c0d0ba0b5adf2d096`. v0.3.0 implementation is merged and approved for GitHub publication. Check [Releases](https://github.com/Atif9988/Drayce-development/releases) for publication status.

## v0.3.0 — Developer experience and performance

- [x] Rojo model and isolated demo project built and hierarchy verified (CI run 50094236963).
- [x] Owner-operated Roblox Studio package demo passed on 2026-12-17; see docs/PACKAGING.md.
- [x] Wally candidate manifest, archive allowlist/source checks and extracted-package Rojo build passed (CI run 50094630745).
- [ ] Separate registry milestone: verify namespace ownership, tool integrity and owner approval before Wally publication. Not required for a GitHub-only release with private manifest.
- [x] Six benchmark workloads executed and observed baseline recorded in docs/BENCHMARKS.md.
- [x] Standalone purchase simulation and Studio package demo passed.
- [x] Installation and package API instructions reviewed against successful CI builds and owner-operated demo.
- [x] Existing six runtime test suites and standalone static analysis passed (reconfirm at release head).
- [x] Owner approved merge and GitHub release separately; PR #2 merged and main CI passed (50097257520).
- [ ] Confirm v0.3.0 GitHub release publication and attached assets. Wally publication remains separate.

## Completed v0.2.0

Six utility reliability improvements, expanded runtime regression coverage, standalone static analysis, hardened CI, API and contribution documentation, and owner-operated Studio smoke verification. Merged and published December 17, 2026. Exact Studio build was not recorded. See the v0.2.0 changelog and release.

## Future candidates

- Community-requested API improvements and actual Roblox profiling.
- Persistence helpers only after a clear use case and safe API design.
- No new modules solely to inflate activity.
