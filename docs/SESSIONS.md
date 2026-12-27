# Session safety (experimental v0.5.0)

This is a low-level, server-only lease protocol, not a production player manager. The low-level Session API has no scheduler, write retries or player connections; the separate experimental [Lifecycle coordinator](LIFECYCLE.md) provides host-driven scheduling. Limited live write/read and owner-operated two-role contention tests have passed. Do not use it for production data.

## Dedicated format and contract

Use a new store or separate keys from v0.4. Every session-v1 record has format, revision, schemaVersion, data and optional lease {owner, fence, expiresAt}. A released record retains format and revision. Never remove/reset keys or write outside this protocol; that defeats fencing. Existing v0.4 plain keys are rejected and require a separately designed migration.

- Acquire(adapter, key, owner, clock, ttl, schemaVersion, defaults, createOnly?): atomically acquires absent/released/expired key; defaults only on absent key. A currently active lease (even same owner) is busy. Different schema is schema_conflict. Optional createOnly=true atomically rejects any existing record with exists, including on callback replay; useful for fresh synthetic tests.
- Handle(key, record): frozen key, owner, fence, revision and schema. Call only with a confirmed result of YOUR own successful Acquire/Save/Renew. This helper is not an authorization mechanism; never use Inspect to construct ownership. Bind each handle to its original adapter and key. Generate a fresh unique owner ID per acquisition (e.g. server-side HttpService:GenerateGUID(false)).
- Save(adapter, handle, clock, ttl, data): conditional data write and renewal; exact owner, fence, revision, schema and live lease required. Renew uses stored data. Release saves a final snapshot and clears the lease in one conditional write.
- Inspect(adapter, key): uncached diagnostic snapshot; not an ownership proof.
- Each successful operation increments revision. A new acquisition takes its new revision as a fence. A stale handle cannot overwrite a newer acquired fence even after clock skew. Use the new confirmed handle after each success; never reuse a previous handle.

Clock must supply trusted integer Unix seconds, such as os.time, non-yielding. TTL is 1–3600 seconds; use a practical margin and renew well before expiry. Clock skew and delays can permit premature takeover or late renewal; fencing protects the stored key against stale writes after takeover, not real-world exclusive execution. Do not treat the lease as protection for purchases or external side effects. Serialize all operations per key, stop gameplay when ownership is uncertain, never extend a local lease based solely on an attempted save.

Statuses: ok, exists, busy, conflict, lost, schema_conflict, corrupt, invalid, exhausted, missing, read_failed, unknown. On unknown or lost/conflict, stop issuing mutations using that handle. An uncached inspection can show current data but cannot establish that an uncertain request is finished or safe to retry. Do not rebuild ownership from inspection or retry writes automatically. Allow the lease to expire and reacquire with a fresh owner after resolving business intent. There is no guarantee that a lost response did not commit.

The final safe revision (2^53 - 1) is reserved for Release. Acquire, Renew and Save return `exhausted` if they would use it. A holder at revision 2^53 - 2 can still release its final snapshot while its lease is valid. A released key at the ceiling requires a separate migration plan. Never reset its revision.

## Roblox adapter

```lua
local options = Instance.new("DataStoreGetOptions")
options.UseCache = false
local store = game:GetService("DataStoreService"):GetDataStore("DrayceSessionSandbox_v1")
local adapter = Persistence.NewDataStoreAdapter(store, options)
```

Only call from trusted server code in an isolated test experience. Construction does not write data. The adapter preserves existing metadata and user IDs, but does not assign IDs to new records; production privacy/user association needs separate design. It uses UpdateAsync and uncached GetAsync. Callback cancellation is normalized only after successful return; errors propagate to the persistence protocol. Mock method-contract tests are not real DataStore verification.

## Recorded verification

CI [50111588015](https://github.com/Atif9988/Drayce-development/actions/runs/50111588015) passed all runtime and static checks after correcting the frozen handle type. Owner-provided Studio Output on 2026-12-18 IST for artifact 17141997728, commit `d9a71c16a4af945dd70e655dcce196644466f50f`, shows the original demo, persistence mock demo, session ownership/save, expiry takeover/stale fencing, release/reopen and final session mock pass. Exact Studio build and local file hash not recorded.

The [isolated live harness](LIVE_TEST.md) is separate and disabled by default. Owner-operated live write and fresh Play-session read passed on 2026-12-27 IST (Coins=70, revision=5, metadata retained). Expiry was simulated in that test. A separate owner-operated live two-role contention run on 2026-12-27 then passed real-time expiry, stale fencing and final release (Coins=70, revision=5). Separate Studio instances reported; process identity not independently verified. See [contention evidence](CONTENTION_TEST.md).

## Release gates

The isolated live harness verified return/cancellation, metadata, read after write and persistence across Play sessions. The two-role live test also passed real-time expiry takeover and stale-owner rejection. Independent OS-process identity and hosted-server behavior remain unverified; see [contention test](CONTENTION_TEST.md). The experimental lifecycle coordinator implements serialized operations, bounded diagnostic reads, scheduling and close/deadline handling. The updated candidate passed isolated [live session](LIVE_TEST.md) and [live lifecycle](LIFECYCLE_LIVE_TEST.md) write/read revalidation on 2026-12-28 IST. Before production claims, verify hosted behavior and design explicit failure recovery and privacy handling. No blind write retry. No production game data.

References: [GlobalDataStore](https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore), [DataStoreGetOptions](https://create.roblox.com/docs/reference/engine/classes/DataStoreGetOptions), [DataStore best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices).
