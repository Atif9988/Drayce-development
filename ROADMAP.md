# Development roadmap

Baseline: [v0.5.1 experimental pre-release](https://github.com/Atif9988/Drayce-development/releases/tag/v0.5.1), published 2026-12-28 IST, tag commit `1ccf445310982200bdefdc37e7bd0e5ad26e7c6b`; three release assets confirmed. v0.3.0 remains latest regular release.

## v0.5.1 — Reliability and safety patch (published experimental pre-release)

- [x] Independent audit and twelve reported fixes; full report and code changes reviewed.
- [x] Eleven standalone suites and both isolated CI jobs passed at audit commit 9e0a85a; no Luau analyzer warnings.
- [x] Updated version metadata and release documentation; candidate CI 52175574278 passed both jobs.
- [x] Targeted owner-operated live session write and restart read passed 2026-12-28 IST. Repeated live lifecycle/contention tests deferred at owner direction (deterministic regressions and reported local Studio audit retained as evidence). Candidate CI-generated hashes recorded.
- [x] Owner approved [PR #5](https://github.com/Atif9988/Drayce-development/pull/5) merge; [main CI 52177398044](https://github.com/Atif9988/Drayce-development/actions/runs/52177398044) passed. Owner-reported downloaded model and demo SHA-256 hashes match the published asset digests; the tag and all three release assets were verified. Published separately as an experimental pre-release on 2026-12-28 IST.

## v0.5.0 — DataStore integration and session safety (published)

- [x] Verify session-v1 atomic ownership, expiry takeover, stale fences, replay, revision conflicts, detached snapshots, uncertain outcomes and release against deterministic tests.
- [x] Verify injected Roblox DataStore method adapter contract and metadata preservation with mocks.
- [x] Owner-operated memory-only Studio session demo passed 2026-12-18 IST; CI run 50111588015, artifact 17141997728.
- [x] Owner-operated live backend write and fresh Play-session read passed on 2026-12-27 IST in an isolated published sandbox; see docs/LIVE_TEST.md.
- [x] Owner-operated two-role live contention logs passed on 2026-12-27 IST, including real-time expiry and stale owner rejection (docs/CONTENTION_TEST.md). Owner reports separate Studio instances; independent process identity not independently verified. Hosted Roblox server testing remains separate.
- [x] Experimental per-key lifecycle coordinator and bounded read retry implemented; deterministic lifecycle tests and package checks passed on 52124060783.
- [x] Owner-operated memory-only lifecycle demo passed 2026-12-27 IST (CI 52124060783, artifact 17982221352); see docs/LIFECYCLE.md.
- [x] Owner-operated local memory-only player-event example passed on 2026-12-27 IST; admission, autosave, disconnect and shutdown report (pending=0, failed=0).
- [x] Owner-operated isolated live lifecycle logs passed 2026-12-27 IST: autosave, renewal, close/release and fresh-session uncached read (Coins=70, revision=4, no lease). Local source provenance not independently verified; see docs/LIFECYCLE_LIVE_TEST.md. No production claim.
- [x] Phase 7 audit findings F1–F3 addressed and regression-tested (CI 52131424931). Full audit reviewed: F4 Wally isolation, F5 plain payload confirmation, F6 sizing guidance and F7 documentation/manifest remediation implemented; both isolated CI jobs passed (52132075404).
- [x] Final candidate regular memory-only Studio demo passed 2026-12-27 IST, including all four lifecycle checks. Both build jobs passed; checksum manifest generated and checked in CI.
- [x] Owner-reported downloaded candidate SHA-256 hashes match both CI-generated file hashes exactly (CI 52132075404).
- [x] Updated candidate memory-only player-event test passed 2026-12-28 IST; pending=0, failed=0.
- [x] Updated candidate live session write and fresh read passed 2026-12-28 IST, including metadata; atomic freshness race separately covered by CI.
- [x] Updated candidate live lifecycle write and fresh read passed 2026-12-28 IST: Coins=70, revision=4, no lease; pending=0, failed=0. See documented test configuration deviation and limitations.
- [x] Complete experimental candidate audit remediation, regression testing, artifact checksum comparison and planned Studio verification. Persistence workload benchmarking and hosted production qualification deferred.
- [x] Owner approved merge; main CI 52171116800 passed, tag and uploaded file hashes verified, experimental pre-release published 2026-12-28 IST.

## Prior releases

- v0.4.0: experimental persistence foundation, seven suites and memory-only Studio demo verified; no live integration.
- v0.3.0: Rojo packages, examples, benchmarks and Studio demo.
- v0.2.0: reliability and test improvements.
- Wally remains private; separate approval and verification required.
