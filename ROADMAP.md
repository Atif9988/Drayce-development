# Development roadmap

Status: proposed v0.2.0 scope; not a release announcement.
Audit baseline: `cb913c825cbd8d0c67116c3ef983cf8dc9ef12b3` (2026-12-17).
Goal: a dependable, standalone Luau toolkit for Roblox and general Luau developers. No proprietary game code or external runtime dependencies.

## P1 — correctness and reliability (release blockers)

- [x] ResourceManager: enforce exact nonnegative integer range (0 through 2^53 - 1); reject overflow before mutation; add regression tests. Initial patch passed runtime CI.
- [x] RateLimiter: reject non-finite clocks and invalid keys; specify clock rollback behavior; provide explicit idle-bucket pruning or a bounded lifecycle policy. Test refill, fractional rates, independent keys and cleanup. Document use of trusted server-derived keys.
- [x] DataValidator: specify permissive default and provide opt-in unknown-field rejection; validate malformed schema constraints; document that validation is not sanitization or authorization. Test optional values, error ordering, unknown fields and invalid schema definitions.
- [ ] Establish static type analysis in CI; fix diagnostics in source and tests, and document standalone versus Roblox-specific limitations.

## P2 — contracts, developer experience and documentation

- [x] Signal: specify synchronous dispatch, listener mutation/reentrancy, error propagation and disconnect semantics; test them and investigate retained listener references. Keep existing defaults unless migration is documented.
- [x] Retry: document single-result and error semantics, idempotency and callback failure; consider optional bounded backoff/retry predicate with injectable scheduling. Test nil/false returns, callback errors and exhaustion.
- [x] TableUtils: document copying of table keys, shared references, metatables and deep nesting limits; add alias and non-table tests.
- [x] Add API reference and examples for each module; local test commands and Studio installation/verification instructions.
- [x] Add SECURITY.md, code of conduct, issue and PR templates; document responsible disclosure, supported versions and maintainer review.
- [ ] Harden CI: review immutable action pinning and Luau archive integrity verification; maintain read-only workflow permissions.
- [x] Prepare a reproducible Studio smoke test. Packaging evaluation deferred to v0.3.x; no unsupported platform claims.
- [ ] Execute Studio smoke test or document explicitly that Studio remains unverified before release.

## Release gate

- [ ] All six modules' runtime and regression tests pass on the proposed release commit.
- [ ] Static analysis passes, with any justified exclusions documented.
- [ ] Roblox Studio smoke tests completed or explicitly marked unverified; no unsupported platform claims.
- [ ] API changes, migration notes and changelog reviewed.
- [ ] No known unresolved P1 defects; review of dependency/workflow security complete.
- [ ] Owner approves merge to main and separately approves publication of the v0.2.0 release.

## Later versions

- v0.3.x candidate: validated packaging, benchmarks, practical community-requested improvements.
- v0.4.x candidate: evaluate persistence helpers only after API contracts and runtime integration are stable.

Priorities may change based on reproduced defects and genuine user feedback. Do not add modules solely to inflate activity.
