# Development roadmap

Published baseline: [v0.3.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.3.0), commit `b528cfa12112d055fab0b4c033f3e6514f4d4bcf`. Both Roblox release assets verified present. v0.4.0 experimental foundation is merged and approved for GitHub publication. See [Releases](https://github.com/Atif9988/Drayce-development/releases) for publication status.

## v0.4.0 — Persistence foundation

- [x] Reviewed experimental single-key contract, callback replay, conditional writes, unknown outcomes and Roblox documentation; limitations documented in docs/PERSISTENCE.md. Live backend integration is not verified.
- [x] Injected adapter, create-only initialization, detached snapshots, revision writes and explicit migration implemented; initial CI passed (50102972718).
- [x] Initial mock regression tests passed for corrupted records, stale writers, replay, uncertain writes, transport failures and invalid data.
- [x] Roblox adapter example documented; isolated Studio mock demo implemented and owner-tested.
- [x] Scope decision: defer session ownership, autosave, ordered retries and shutdown behavior to a separately designed and tested milestone; not part of the experimental foundation.
- [x] Initial seven runtime suites, static analysis and package builds passed; reconfirm at final head.
- [x] Owner-operated Studio mock demo passed on 2026-12-17 (CI artifact 17139796393); live backend integration not verified.
- [ ] Before claiming production or live DataStore support: isolated published test experience, cancellation/return verification, read/write/restart tests, multi-server conflict tests and player lifecycle safety review. Not covered by experimental release scope.
- [x] Owner approved merge and GitHub publication separately; PR #3 merged, main CI passed (50106752245).
- [ ] Confirm GitHub v0.4.0 publication and both attached Roblox assets. Wally publication is not authorized.

## Completed releases

- [v0.3.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.3.0): Rojo model/demo, local private Wally package checks, benchmarks, examples, verified Studio demo; both release assets attached.
- [v0.2.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.2.0): six utility reliability improvements, tests, CI, documentation, Studio smoke.
- Wally remains private; namespace ownership, tool integrity and separate publication approval outstanding.

## Future candidates

- Player session lifecycle and crash recovery only after persistence contracts are reviewed.
- Community feedback and measured performance improvements.
