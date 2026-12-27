# Player lifecycle milestone — design and acceptance criteria

Initial coordinator implemented; see [API and limitations](LIFECYCLE.md). Local Studio event and owner-operated isolated live lifecycle logs passed before and after Phase 7 remediation; experimental release approval remains pending. Preserve existing Session calls and the separate session-v1 format; the candidate adds an optional create-only acquisition flag. This design does not grant production readiness.

## State and concurrency

An application-owned coordinator binds a session to its original adapter, key and unique owner. States: opening, active, closing, closed, uncertain/lost. Serialize all yielding backend operations per key, use entry identity guards to reject late queued callbacks and prevent mutation while a close or save is in flight. Never make defaults available as loaded data after a read/write failure. Keep validated detached snapshots with identity-token compare-and-replace and track dirty state; only a confirmed save clears the corresponding dirty state. A failed or uncertain mutation stops further mutation under that handle. No automatic write retry, no ownership derived from Inspect. On confirmed save/renew adopt only its returned handle and expiry; halt local gameplay before expiry with a safety margin. Local clocks and lease expiry do not guarantee exclusive external side effects.

## Scheduling and shutdown

Inject scheduling and clocks for deterministic tests. Bounded retry with backoff applies only to diagnostic uncached reads after read_failed, never an unknown write or a busy acquisition. Autosave/renewal must be scheduled well before expiry, rate-limited, and never overlap another operation on the key. Disconnect closes the local record to mutations immediately, then attempts at most one confirmed final release when safe. Shutdown stops admissions, coordinates closing under a shared deadline, records unresolved/uncertain outcomes, and does not claim that an in-flight platform call can be cancelled. Roblox player-event binding, privacy/user-ID association and purchase idempotency require separate integration review.

## Acceptance tests

- Duplicate open, save overlap, stale generation, disconnect during in-flight acquire/save, and shutdown admission race.
- Detached mutation isolation; invalid input cannot dirty state; saves preserve newer local changes or prevent overlapping mutation.
- Expiry safety margin, renewal scheduling, clock rollback, missed tick and overdue request.
- Backend failures before/after commit; uncertain state is terminal for the current handle; no hidden write retries.
- Bounded read retry, backoff, exhausted budgets, disconnect/final release and bounded shutdown with outstanding operations.
- Existing plain and session tests stay green; memory-only Studio lifecycle smoke; isolated live integration for lifecycle claims.

No production migration or use on actual player keys is authorized by this plan.
