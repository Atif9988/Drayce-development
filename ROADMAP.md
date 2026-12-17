# Development roadmap

Status: proposed v0.2.0 scope; not a release announcement.
Audit baseline: `cb913c825cbd8d0c67116c3ef983cf8dc9ef12b3` (2026-12-17).
Goal: a dependable, standalone Luau toolkit for Roblox and general Luau developers. No proprietary game code or external runtime dependencies.

## P1 — correctness and reliability (release blockers)

- [x] ResourceManager: enforce exact nonnegative integer range (0 through 2^53 - 1); reject overflow before mutation; add regression tests. Initial patch passed runtime CI.
- [x] RateLimiter: reject non-finite clocks and invalid keys; specify clock rollback behavior; provide explicit idle-bucket pruning or a bounded lifecycle policy. Test refill, fractional rates, independent keys and cleanup. Document use of trusted server-derived keys.
- [x] DataValidator: specify permissive default and provide opt-in unknown-field rejection; validate malformed schema constraints; document that validation is not sanitization or authorization. Test optional values, error ordering, unknown fields and invalid schema definitions.
- [x] Static type analysis passes for standalone source and tests (run 50087139954).

## P2 — contracts, developer experience and documentation

- [x] Signal: specify synchronous dispatch, listener mutation/reentrancy, error propagation and disconnect semantics; test them and investigate retained listener references. Keep existing defaults unless migration is documented.
- [x] Retry: document single-result and error semantics, idempotency and callback failure; consider optional bounded backoff/retry predicate with injectable scheduling. Test nil/false returns, callback errors and exhaustion.
- [x] TableUtils: document copying of table keys, shared references, metatables and deep nesting limits; add alias and non-table tests.
- [x] Add API reference and examples for each module; local test commands and Studio installation/verification instructions.
- [x] Add SECURITY.md, code of conduct, issue and PR templates; document responsible disclosure, supported versions and maintainer review.
- [x] Harden CI: pin checkout to a verified commit, disable credential persistence, verify pinned Luau release archive SHA-256, retain read-only permissions.
- [x] Prepare a reproducible Studio smoke test. Packaging evaluation deferred to v0.3.x; no unsupported platform claims.
- [x] Owner executed Roblox Studio smoke test; all six checks passed (see docs/STUDIO_TESTING.md).

## Release gate

- [x] All six modules' runtime and regression tests passed on tested source commit b690793; reconfirm CI on release head.
- [x] Standalone source and test static analysis passed on b690793; reconfirm CI on release head.
- [x] Roblox Studio smoke test passed in owner-operated test place; exact Studio build not recorded.
- [ ] API changes, migration notes and changelog reviewed.
- [ ] No known unresolved P1 defects; review of dependency/workflow security complete.
- [ ] Owner approves merge to main and separately approves publication of the v0.2.0 release.

## Later versions

- v0.3.x candidate: validated packaging, benchmarks, practical community-requested improvements.
- v0.4.x candidate: evaluate persistence helpers only after API contracts and runtime integration are stable.

Priorities may change based on reproduced defects and genuine user feedback. Do not add modules solely to inflate activity.
