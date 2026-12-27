# Development roadmap

Baseline: [v0.4.0 experimental pre-release](https://github.com/Atif9988/Drayce-development/releases/tag/v0.4.0), commit `c7cdbda2683110f0df1addbf88f83b542354a42a`; both attached assets confirmed. v0.3.0 remains latest regular release.

## v0.5.0 — DataStore integration and session safety

- [x] Verify session-v1 atomic ownership, expiry takeover, stale fences, replay, revision conflicts, detached snapshots, uncertain outcomes and release against deterministic tests.
- [x] Verify injected Roblox DataStore method adapter contract and metadata preservation with mocks.
- [x] Owner-operated memory-only Studio session demo passed 2026-12-18 IST; CI run 50111588015, artifact 17141997728.
- [x] Owner-operated live backend write and fresh Play-session read passed on 2026-12-27 IST in an isolated published sandbox; see docs/LIVE_TEST.md.
- [x] Owner-operated two-role live contention logs passed on 2026-12-27 IST, including real-time expiry and stale owner rejection (docs/CONTENTION_TEST.md). Owner reports separate Studio instances; independent process identity not independently verified. Hosted Roblox server testing remains separate.
- [x] Experimental per-key lifecycle coordinator and bounded read retry implemented; deterministic lifecycle tests and package checks passed on 52124060783.
- [x] Owner-operated memory-only lifecycle demo passed 2026-12-27 IST (CI 52124060783, artifact 17982221352); see docs/LIFECYCLE.md.
- [x] Owner-operated local memory-only player-event example passed on 2026-12-27 IST; admission, autosave, disconnect and shutdown report (pending=0, failed=0).
- [x] Owner-operated isolated live lifecycle logs passed 2026-12-27 IST: autosave, renewal, close/release and fresh-session uncached read (Coins=70, revision=4, no lease). Local source provenance not independently verified; see docs/LIFECYCLE_LIVE_TEST.md. No production claim.
- [ ] Phase 7 independent audit identified admission capacity retention, stale detached edit and legacy harness freshness issues. Targeted fixes/regression tests added; CI, full audit report review and final Studio revalidation remain pending. Owner approval for merge and separate publication.

## Prior releases

- v0.4.0: experimental persistence foundation, seven suites and memory-only Studio demo verified; no live integration.
- v0.3.0: Rojo packages, examples, benchmarks and Studio demo.
- v0.2.0: reliability and test improvements.
- Wally remains private; separate approval and verification required.
