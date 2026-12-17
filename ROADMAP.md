# Development roadmap

Baseline: [v0.4.0 experimental pre-release](https://github.com/Atif9988/Drayce-development/releases/tag/v0.4.0), commit `c7cdbda2683110f0df1addbf88f83b542354a42a`; both attached assets confirmed. v0.3.0 remains latest regular release.

## v0.5.0 — DataStore integration and session safety

- [x] Verify session-v1 atomic ownership, expiry takeover, stale fences, replay, revision conflicts, detached snapshots, uncertain outcomes and release against deterministic tests.
- [x] Verify injected Roblox DataStore method adapter contract and metadata preservation with mocks.
- [x] Owner-operated memory-only Studio session demo passed 2026-12-18 IST; CI run 50111588015, artifact 17141997728.
- [ ] Live backend write and restart-read phases (separate guarded sandbox harness; docs/LIVE_TEST.md).
- [ ] Independent server contention and real-time expiry tests; not covered by the single-server live harness.
- [ ] Design per-key serialized lifecycle, controlled read retries, autosave, disconnect and bounded shutdown; do not claim production readiness.
- [ ] Review safety and test results before release; owner approval for merge and separate publication.

## Prior releases

- v0.4.0: experimental persistence foundation, seven suites and memory-only Studio demo verified; no live integration.
- v0.3.0: Rojo packages, examples, benchmarks and Studio demo.
- v0.2.0: reliability and test improvements.
- Wally remains private; separate approval and verification required.
