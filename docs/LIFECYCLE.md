# Lifecycle coordinator (experimental v0.5.x)

The stored session-v1 format is unchanged; the low-level Session.Acquire API adds an optional create-only flag. Existing calls remain compatible. The Lifecycle API is a host-driven coordinator, not a complete player data service. It has no background tasks of its own. Do not deploy for production player records.

## Configuration and API

```lua
local manager = Persistence.Lifecycle.new({
    adapter = adapter, clock = os.time, elapsed = time,
    ttl = 90, safetyMargin = 15, saveInterval = 30,
    maxEntries = 100, maxInFlight = 4,
})
```

Use one coordinator per dedicated adapter/key namespace. Both clocks must be trusted, non-yielding and monotonic within a process (clock is integer Unix seconds; elapsed is monotonic elapsed seconds). Clock rollback or invalid readings latch failure. Interval plus margin must be less than TTL; choose a realistic margin for network delays. Do not mutate injected dependencies. Supply fresh unique server owner IDs per acquisition.

| API | Contract |
| --- | --- |
| Open(key, owner, schema, defaults) | Reserves a key before a yielding acquisition; only confirmed records become active. Rejects duplicate keys, capacity and shutdown. Confirmed no-write admission rejection (busy, schema_conflict, corrupt, invalid, exhausted) returns that status and releases the reservation; unknown acquisition stays quarantined. |
| Get(key) | Returns status, detached copy and opaque local snapshot token only when active, not busy, not closing, and before the safety margin. |
| Replace(key, data, expectedToken) | Validates and detaches a new snapshot only if the token from Get still matches. A missing/stale token returns conflict; success invalidates previous tokens and marks dirty. No backend call. |
| Step(key) | One due save (dirty) or renewal (clean), or final release if closing. May yield. No overlapping operations. |
| Pump(dispatch) | Schedules due/closing keys in rotating key order, bounded by configured concurrency, including queued reservations. Pass a trusted non-yielding dispatch such as a wrapper around task.spawn. No hidden scheduler. |
| RequestClose(key) | Immediately blocks access and future mutations; if an operation is in flight it can finish but cannot reopen gameplay. Pump later performs at most one safe release. |
| Status(key) / Keys() | Detached diagnostic metadata and sorted tracked keys. |
| Forget(key) | Removes local bookkeeping only for confirmed closed keys without queued or in-flight work. Does not delete backend data. |
| BeginShutdown(seconds) | Stops admissions and marks sessions closing. 0–25 second elapsed budget, cannot be extended. |
| ShutdownStatus() | Returns complete, expired, pending and failed keys. Complete means no pending keys, not necessarily success: check failed separately. |
| InspectWithRetry(adapter, key, attempts, elapsed, budget, wait) | On Persistence.Lifecycle, not the manager. Diagnostic uncached reads only; up to five attempts, 1/2/4/8-second backoff, max 60-second scheduling budget. Only read_failed is retryable; no write or ownership recovery. |

The application must check Get/Replace statuses every time, not cache readiness. Derive an edit from the detached snapshot returned with its token; pass that exact token to Replace. On conflict, fetch the latest snapshot and explicitly recompute the intended edit (not a blind retry of stale data). Tokens are local identities, not persisted revisions, and cannot be reused after reopening or across keys. The required token has been part of the published experimental API since v0.5.0. During a yielding save, local reads and replacements are rejected (simple consistency policy, not seamless gameplay). A failed/unknown write quarantines that key for this coordinator's lifetime and discards the local snapshot; dirty metadata may indicate unconfirmed changes. No automatic restoration, retry, re-acquisition or Inspect-derived handle. A later diagnostic read cannot prove an uncertain request is finished. Recovery requires an external operator/application policy. Failed entries count toward capacity and cannot be forgotten automatically. Confirmed closed entries may be forgotten and reopened using a new owner. Late dispatch callbacks cannot operate on a replacement entry. Closing while busy leaves pending work visible; no new write starts after shutdown deadline. An already yielding platform request cannot be cancelled and may complete late.

After close finishes, Get and Replace return `closed` or `failed` even during shutdown. They report `closing` only while close is pending. At the last usable lease revision (2^53 - 2), the next due Step saves and releases in one write instead of renewing. Check the resulting state before continuing gameplay.

## Roblox host example

See examples/roblox/lifecycle-events.server.luau, built as the separate DrayceLifecycleEvents.rbxlx. This example only runs in an unpublished local Studio place, uses synthetic IDs and memory storage, and has no live backend. PlayerAdded opens a record, PlayerRemoving marks closing, a periodic task calls Pump, BindToClose blocks new admissions and polls until completion/deadline. No actual economy, real user IDs or privacy association. Roblox's BindToClose platform limit is 30 seconds; the sample uses 20 seconds to leave margin. See https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose.

## Verification

Deterministic tests cover snapshots, invalid inputs, due saves and renewals, overlapping operations, disconnect during acquisition/save, rollback, missed expiry margin, before/after commit failures, capacity, shutdown admission/deadline, bounded dispatch and diagnostic read retry. The memory-only regular demo exercises four lifecycle scenarios. The separate local-only player-event example passed owner-operated Studio admission, autosave, disconnect and shutdown reporting. A subsequent isolated live lifecycle write/read run also passed; see the evidence and local source provenance limitation below. Prior session-only tests are separate. Production needs real player-event and hosted-server tests, budgets, user-ID/privacy association, schema migration, operational recovery, and purchase idempotency. No guarantees for external side effects or server crash data preservation.

### Recorded Studio mock verification

Owner-provided Roblox Studio server Output on 2026-12-27 IST at 20:18:34 confirmed the original package, persistence, session and all four lifecycle mock checks (autosave/renewal, disconnect/final release, uncertain write quarantine, shutdown admission/failure reporting), ending in `Drayce lifecycle mock demo passed`. Build [CI 52124060783](https://github.com/Atif9988/Drayce-development/actions/runs/52124060783), artifact 17982221352, commit `12161666b88f99a221704e4df61b17186de69081`. Memory-only storage and injected clock; exact Studio version and local file hash not independently recorded. At the time of this mock run, actual player-event and live lifecycle tests were still pending.

### Recorded Studio player-event verification

Owner-provided Studio server Output on 2026-12-27 IST showed PlayerAdded opening a synthetic record at 20:23:35.864, autosave confirmed at 20:23:45.088, PlayerRemoving requested close at 20:23:49.584 and BindToClose reported pending=0, failed=0 at 20:23:49.995. Earlier screenshot also showed successful admission/autosave. [CI 52124060783](https://github.com/Atif9988/Drayce-development/actions/runs/52124060783), artifact 17981961634, commit `12161666b88f99a221704e4df61b17186de69081`. Local memory-only event example; no live backend or independent local file hash/Studio build verification.

See [isolated live lifecycle procedure and evidence](LIFECYCLE_LIVE_TEST.md).

### Recorded live lifecycle verification

Owner-provided Studio logs on 2026-12-27 IST confirm live acquisition at 20:44:55, autosave Coins=80/revision=2 at 20:45:07, renewal revision=3 at 20:45:18, PlayerRemoving and final snapshot at 20:45:23, closed/pending=0/failed=0 at 20:45:24, and fresh Play-session uncached read Coins=70/revision=4/no lease at 20:46:37. Reference [CI 52126206538](https://github.com/Atif9988/Drayce-development/actions/runs/52126206538), artifact 17982618247, commit `1431a03bcabd7fb712f6c492cf77807f6817594b`. Initial run failed before acquisition with missing Lifecycle export; owner used Codex to troubleshoot the local sandbox and reran with a fresh synthetic test ID. Exact local repair, source hash and Studio version were not independently verified; successful logs are consistent with the reference harness, not proof of byte-identical local code. Hosted-server behavior, crash recovery, real-player privacy association and production readiness remain unverified.

## Sizing and operational limits

See [persistence sizing](BENCHMARKS.md#persistence-sizing-experimental). Pump's concurrency limit is not a request-rate budget. The host owns admission, throttling, failure recovery and scheduling. Keep the periodic cadence and payload size within measured platform budgets, and leave time to renew before the safety margin. The configured entry limit is not a demonstrated production capacity.

Example of a non-yielding local edit: get the latest detached snapshot and token, validate the intended change, then call Replace with that same token. Never pair an old snapshot with a freshly fetched token. If Replace reports conflict, explicitly recompute the operation from a new snapshot rather than reusing stale data.

```lua
local status, data, token = manager.Get(key)
if status == "ok" and data and token then
    data.Coins += 5 -- illustrative server-authorized edit
    local changed = manager.Replace(key, data, token)
    -- Check changed before acknowledging this local edit; not a durable save.
end
```

### Phase 7 candidate mock verification

Owner-provided Studio Output on 2026-12-27 IST at 21:17:53 confirms all four final candidate memory-only demos passed: package, plain persistence, session fencing and lifecycle (autosave/renewal, disconnect/release, uncertain-write quarantine, shutdown). Candidate [CI 52132075404](https://github.com/Atif9988/Drayce-development/actions/runs/52132075404), artifact 17985146673, commit `e445d0d92a2225ceee54a765b25ab8b87abba4bb`. A later built-in Studio StartPage SSL request failure was unrelated to the completed mock tests. Owner subsequently reported matching candidate model and demo SHA-256 hashes; exact Studio version was not verified. Earlier live evidence predates Phase 7 changes; the subsequent candidate live revalidation is recorded below.

### Phase 7 candidate player-event verification

Owner-provided Studio server Output on 2026-12-28 IST shows the updated memory-only player-event example acquired a synthetic record at 02:14:31.436, confirmed autosave at 02:14:41.142, requested close on PlayerRemoving at 02:14:51.193, and reported BindToClose pending=0, failed=0 at 02:14:51.194. Candidate CI 52132075404, artifact 17985146680, source commit `e445d0d92a2225ceee54a765b25ab8b87abba4bb`. This verifies owner-operated local event integration after Phase 7 changes, not live backend behavior. Exact event artifact local hash and Studio version not independently recorded.

### Phase 7 candidate live lifecycle verification

Owner-provided Studio server Output on 2026-12-28 IST shows final candidate live lifecycle acquisition at 02:28:06.840, autosave Coins=80/revision=2 at 02:28:18.257, renewal revision=3 at 02:28:29.306, final snapshot and close requested at 02:28:34.286, and write passed with pending=0, failed=0, state=closed at 02:28:35.391. Fresh Play-session read at 02:30:19.640 confirmed Coins=70, revision=4, no lease and read passed. Candidate CI 52132075404, lifecycle live artifact 17985501163, source commit `e445d0d92a2225ceee54a765b25ab8b87abba4bb`; matching package imported from the session artifact by owner. The older LiveTest read-only script also ran during write and final read (separate store/key, no mutation). An intervening read attempt logged only LiveTest and is not counted as lifecycle evidence. This configuration deviation is recorded; the lifecycle assertions and fresh read independently passed. Exact imported source hashes, executed bytes, Studio version and access settings not independently verified. No hosted-server, crash recovery or production readiness claim.

## v0.5.1 patch verification

Owner-supplied independent audit of published v0.5.0 identified twelve defects (one high, five medium, six low; no critical identified within scope). Fix commit `9e0a85a978c2de9410929bb2e532313768fa99c9`, [PR #5](https://github.com/Atif9988/Drayce-development/pull/5), [CI 52174680641](https://github.com/Atif9988/Drayce-development/actions/runs/52174680641): eleven standalone suites and static analysis of 21 files passed; both CI jobs passed. The audit reports ten Studio-compatible suites, memory-only demos and events, forced-GC cleanup checks, rejection of four intentionally incomplete sandbox builds, and no Gitleaks pattern matches across fetched history/proposed changes and 284 distinct file versions. Local audit execution, exact Studio/runtime provenance and credential scan are not independently reproduced here; pattern scanning is not proof of absence of secrets. No live DataStore or hosted-server tests were performed by that audit.
