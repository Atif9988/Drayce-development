# Development roadmap

Published baseline: [v0.3.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.3.0), commit `b528cfa12112d055fab0b4c033f3e6514f4d4bcf`. Both Roblox release assets verified present. v0.4.0 is in development.

## v0.4.0 — Persistence foundation

- [ ] Review persistence contracts and failure model before release.
- [x] Injected adapter, create-only initialization, detached snapshots, revision writes and explicit migration implemented; initial CI passed (50102972718).
- [x] Initial mock regression tests passed for corrupted records, stale writers, replay, uncertain writes, transport failures and invalid data.
- [x] Roblox adapter example documented; isolated Studio mock demo implemented (runtime verification pending).
- [ ] Evaluate session ownership, autosave, ordered retries and shutdown behavior separately; do not imply production-ready player lifecycle without those tests.
- [x] Initial seven runtime suites, static analysis and package builds passed; reconfirm at final head.
- [ ] Owner-operated Studio mock demo runtime; live backend integration not yet verified.
- [ ] Owner approves merge and separately approves GitHub publication.

## Completed releases

- [v0.3.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.3.0): Rojo model/demo, local private Wally package checks, benchmarks, examples, verified Studio demo; both release assets attached.
- [v0.2.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.2.0): six utility reliability improvements, tests, CI, documentation, Studio smoke.
- Wally remains private; namespace ownership, tool integrity and separate publication approval outstanding.

## Future candidates

- Player session lifecycle and crash recovery only after persistence contracts are reviewed.
- Community feedback and measured performance improvements.
