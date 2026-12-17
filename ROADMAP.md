# Development roadmap

Published baseline: [v0.3.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.3.0), commit `b528cfa12112d055fab0b4c033f3e6514f4d4bcf`. Both Roblox release assets verified present. v0.4.0 is in development.

## v0.4.0 — Persistence foundation

- [ ] Review persistence contracts and failure model before release.
- [ ] Implement and test injected adapter, create-only initialization, detached snapshots, conditional revision writes and explicit schema migration.
- [ ] Cover malformed records, stale writers, callback replay, uncertain commit, failure before commit, serialization and resource limits.
- [ ] Add Roblox adapter example with uncached reads, isolated Studio mock demo and developer documentation.
- [ ] Evaluate session ownership, autosave, ordered retries and shutdown behavior separately; do not imply production-ready player lifecycle without those tests.
- [ ] Verify all legacy tests, new static analysis, packaging and Studio runtime.
- [ ] Owner approves merge and separately approves GitHub publication.

## Completed releases

- [v0.3.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.3.0): Rojo model/demo, local private Wally package checks, benchmarks, examples, verified Studio demo; both release assets attached.
- [v0.2.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.2.0): six utility reliability improvements, tests, CI, documentation, Studio smoke.
- Wally remains private; namespace ownership, tool integrity and separate publication approval outstanding.

## Future candidates

- Player session lifecycle and crash recovery only after persistence contracts are reviewed.
- Community feedback and measured performance improvements.
