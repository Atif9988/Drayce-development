# Changelog

This file records meaningful changes by version. Publication status and release dates are authoritative on the [GitHub Releases page](https://github.com/Atif9988/Drayce-development/releases).

## Unreleased

## [0.5.1] - 2026-12-28 (experimental pre-release)

### Fixed
- Plain migrations compare the original payload with the stored record on every atomic callback. A mismatched snapshot returns `conflict`.
- Sessions reserve the last safe revision for release. Lifecycle saves and closes on the next due step at that limit.
- Lifecycle reads and edits report terminal states after close. Completed and rejected scheduler callbacks release the coordinator.
- Repeated rate-limit denials no longer delay a fractional refill. Clearing a limiter, pruning its last bucket and disconnecting all signal listeners release peak table capacity.
- ResourceManager rejects malformed costs before any deduction and skips zero-cost entries without creating balances.
- Contention checks sample the clock once per acquisition callback and stop on late results. Build checks verify the embedded utility package in every sandbox and the Wally model.

### Verification and compatibility
- Owner-supplied independent audit of published v0.5.0 identified twelve defects (one high, five medium, six low; no critical identified within scope). Fix commit `9e0a85a978c2de9410929bb2e532313768fa99c9`, [PR #5](https://github.com/Atif9988/Drayce-development/pull/5), [CI 52174680641](https://github.com/Atif9988/Drayce-development/actions/runs/52174680641): eleven standalone suites and static analysis of 21 files passed; both CI jobs passed. The audit reports ten Studio-compatible suites, memory-only demos and events, forced-GC cleanup checks, rejection of four intentionally incomplete sandbox builds, and no Gitleaks pattern matches across fetched history/proposed changes and 284 distinct file versions. Local audit execution, exact Studio/runtime provenance and credential scan are not independently reproduced here; pattern scanning is not proof of absence of secrets. No live DataStore or hosted-server tests were performed by that audit.
- Stored formats unchanged. Pass the unchanged Read snapshot into Migrate; apply edits inside migration steps. Get/Replace report terminal closed/failed states. Resource names must be strings. The last safe revision is reserved for release. Wally remains private. Targeted live session verification passed; repeated live lifecycle and contention testing deferred.
- Owner-provided Studio Output on 2026-12-28 IST confirms v0.5.1 isolated live session write passed at 03:23:10.816 (acquire/cancellation, save/renew/stale fencing with simulated expiry, release/uncached read, metadata preservation). Fresh Play-session read passed at 03:23:45.616, Coins=70, revision=5, metadata preserved. Both phases used the same fresh synthetic ID. The initial safety-guard refusal occurred before any backend operation; configuration was checked before the successful write. Reference [CI 52175574278](https://github.com/Atif9988/Drayce-development/actions/runs/52175574278), artifact 18001878900, commit `a9384d777d97b4b74b4b3977714a95b524d7fe0a`. Owner imported the package and test script into the existing isolated private sandbox; exact executed local source hashes, Studio version and access settings not independently verified. Owner elected to defer repeated live lifecycle and contention tests for this experimental patch; deterministic regressions and reported local Studio audit cover those changes, not live revalidation. Hosted-server, crash recovery and production readiness remain unverified.

- Published as an experimental pre-release on 2026-12-28 IST: [main CI 52177398044](https://github.com/Atif9988/Drayce-development/actions/runs/52177398044) passed, tag commit `1ccf445310982200bdefdc37e7bd0e5ad26e7c6b` and all three release assets verified. Owner-reported model and demo SHA-256 hashes matched the published asset digests. No further production qualification is claimed.

## [0.5.0] - 2026-12-28 (experimental pre-release)

### Added
- Experimental Persistence.Session with atomic leases, revision fencing, renewal, release and expiry takeover on dedicated session-v1 records.
- Injected Standard DataStore method adapter with uncached reads, cancellation handling and metadata/user-ID preservation on existing keys.
- Session and adapter contract regression tests plus memory-only Studio demo.
- Separate, disabled-by-default live DataStore sandbox and restart-read test procedure.
- Guarded independent Studio-server contention harness, separate artifact and deterministic orchestration/failure tests; owner-operated live contention run passed.

- Experimental Lifecycle coordinator: detached snapshots, serialized saves, periodic save/renew scheduling via bounded host pump, close admission barrier, terminal write-failure quarantine, bounded diagnostic read retries and shutdown reporting.
- Deterministic lifecycle tests, expanded regular memory-only demo and separate local-only player-event example.

### Verification
- Owner-operated Studio session mock passed on 2026-12-18 IST.
- Isolated live DataStore write and fresh Play-session read passed on 2026-12-27 IST, including Coins=70, revision=5 and metadata persistence. Expiry was simulated in that test.
- Owner-operated two-role live contention passed on 2026-12-27 IST, including actual expiry, higher fence acquisition, rejected stale write and final Coins=70/revision=5/no lease. Separate Studio instances reported; process identity not independently verified.

- Owner-operated memory-only lifecycle demo passed 2026-12-27 IST, including all four lifecycle checks; actual player-event and live lifecycle verification were pending at that point.

- Owner-operated local memory-only player-event test passed on 2026-12-27 IST, including admission, autosave, disconnect and shutdown reporting (pending=0, failed=0).
- Owner-operated guarded live lifecycle write and fresh-session read passed on 2026-12-27 IST (Coins=70, revision=4, no lease; zero pending/failed sessions). Initial local missing-export error resolved through owner-directed troubleshooting; exact local repair/source provenance not independently verified.

- Final Phase 7 candidate regular memory-only Studio demo passed 2026-12-27 IST (CI 52132075404); earlier live tests are not final-candidate live revalidation.

- Updated candidate memory-only player-event integration passed 2026-12-28 IST with confirmed autosave and zero pending/failed at shutdown.

- Updated candidate live session write and restart read passed 2026-12-28 IST (Coins=70, revision=5, metadata preserved).

- Updated candidate isolated live lifecycle write and fresh-session read passed 2026-12-28 IST (Coins=70, revision=4, no lease, zero pending/failed). Older read-only LiveTest also ran on a separate record; see documented deviation and limitations.

### Fixed (Phase 7 audit)
- Confirmed no-write lifecycle admission rejection releases capacity; uncertain acquisitions remain quarantined.
- Require a matching local snapshot token for Replace to reject stale detached edits; update all development examples. This changed the lifecycle API during pre-release development, before v0.5.0 publication.
- Atomic create-only Session.Acquire option prevents legacy live harness reuse races, including callback replay.

- Isolate unverified-digest Wally compatibility tooling from distributable CI artifacts; generate SHA-256 manifest for the model and demo.
- Confirm plain persistence payloads alongside revision/schema; report unexpected responses as unknown.
- Clarify sizing, earlier live evidence and release verification boundaries.

### Safety
- Session keys use a separate format; v0.4 plain-record methods must not be mixed with session keys. Lifecycle is experimental and host-driven; hosted-server testing, independent process identity, local source provenance and production readiness remain unverified.

## [0.4.0] - 2026-12-17

### Added
- Experimental Persistence module with injected backend, detached snapshots, create-only initialization, revision-checked saves, explicit schema migration, and uncertain-write handling.
- Mock adapter regression tests covering stale writers, callback replay, corrupted records, invalid payloads and transport failures.
- Memory-only Studio persistence demo, adapter example and documented safety boundaries.

### Verification
- Owner-operated Studio demo passed on 2026-12-17: original package, stale write rejection, migration and simulated uncertain-write reconciliation. No live backend test or production-readiness claim.

### Compatibility
- Existing six modules unchanged. The Roblox package adds one module; Wally remains private.

## [0.3.0] - 2026-12-17

### Added
- Roblox package entry point, Rojo model and demo project, private Wally candidate manifest.
- Standalone and Roblox purchase examples, benchmark harness and packaging documentation.

### CI
- Execute standalone example and informational benchmarks; build and inspect Rojo model and demo structure.
- Add local Wally archive allowlist/source verification, extracted archive model build, and downloadable Rojo build artifacts.

### Documentation
- Refresh current release status and v0.3.0 roadmap. Record successful owner-operated Roblox Studio package demo. Wally registry publication remains a separate, unapproved milestone.

## [0.2.0] - 2026-12-17

### Added
- RateLimiter: explicit PruneIdle to reclaim idle, fully refilled buckets without granting extra capacity.
- DataValidator: opt-in unknown-field rejection and malformed-rule detection.
- Retry: optional shouldRetry predicate for early termination.

### Fixed
- RateLimiter: validate finite clock values and keys; clamp backward readings globally and reject unsafe capacity.
- Signal: disconnect releases stored callbacks and owner references while preserving synchronous fail-fast dispatch.
- TableUtils: iterative graph copying avoids recursion depth failures; preserves cycles and shared table identity.
- DataValidator: raw field access prevents metatable-provided values satisfying required fields.
- Retry: validate callbacks, options and safe attempt counts.
- ResourceManager: reject amounts and resulting balances above 9,007,199,254,740,991 (2^53 - 1) to prevent unsafe integer arithmetic. This tightens the accepted input range; callers relying on larger balances must migrate to a suitable exact representation.

### CI
- Pin checkout to a verified commit, disable credential persistence, check Luau release archive SHA-256 and run standalone static type analysis.
- Correct type diagnostics in DataValidator and ResourceManager and make test assertions type-correct.

### Tests
- Cover the maximum safe balance, addition overflow without balance mutation, unsafe initial values and unaffordable multi-resource spending.
- Add regression coverage for all remaining modules (clock rollback, idle cleanup, schema errors, listener mutation, retry predicates and deep table graphs).
- All six Roblox Studio server smoke checks passed in the owner's test place on 2026-12-17 (see docs/STUDIO_TESTING.md).

### Documentation
- Establish a prioritized v0.2.0 roadmap and release acceptance criteria.
- Add API reference, local test instructions, Studio smoke procedure, security policy, code of conduct, and issue/PR templates.

## [0.1.0] - 2026-12-15

- Initial release of TableUtils, Signal, RateLimiter, Retry, DataValidator and ResourceManager.
- Standalone Luau runtime tests and GitHub Actions workflow.
- MIT license, installation instructions and contribution guidelines.

[0.4.0]: https://github.com/Atif9988/Drayce-development/releases/tag/v0.4.0
[0.3.0]: https://github.com/Atif9988/Drayce-development/releases/tag/v0.3.0
[0.2.0]: https://github.com/Atif9988/Drayce-development/releases/tag/v0.2.0
[0.1.0]: https://github.com/Atif9988/Drayce-development/releases/tag/v0.1.0

[0.5.0]: https://github.com/Atif9988/Drayce-development/releases/tag/v0.5.0
[0.5.1]: https://github.com/Atif9988/Drayce-development/releases/tag/v0.5.1
