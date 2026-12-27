# Persistence — experimental foundation

The v0.4 plain-record API is an experimental foundation, verified using mock storage only. v0.5 adds a separate [session-v1 API](SESSIONS.md); do not mix formats or use the plain API on session keys. Do not replace production player data systems with it.

## Contract

A dedicated, server-owned key contains exactly {revision, schemaVersion, data}. A revision is a positive safe integer. Create only writes an absent key; Save only writes if both the stored revision and schema match the expected values. Every successful write advances revision by one. Never delete, reset or write these keys using another system: resetting revisions permits stale writers (ABA). A corrupt record is never silently replaced. This is not a transaction across multiple keys.

An injected adapter supplies read(key) and update(key, transform). The read operation must bypass caching for reconciliation. The update must be atomic, may invoke transform repeatedly with newer values, must cancel when it returns nil, and must return the committed value or nil on cancellation. Backend errors must throw. The transform is pure, non-yielding and has no external side effects. This module has no service access and no runtime dependency.

Statuses: ok (detached record), missing (read only), invalid (input or migration), conflict (revision/schema or existence mismatch), corrupt (stored format rejected), read_failed (backend read failed), unknown (write outcome cannot be confirmed). On unknown, halt writes for that key and reconcile with an uncached read; a failed call can have committed. Do not retry blindly, overwrite from defaults, or assume a refund is safe. A later read may not prove which writer committed. On conflict, reread and resolve intent explicitly.

Create(adapter, key, schemaVersion, data); Read(adapter, key); Save(adapter, key, expectedRevision, schemaVersion, data); Migrate(adapter, key, readRecord, targetSchema, steps). Migrations are explicit sequential pure transformations indexed by old schema version; each is applied to detached data before a conditional write. They cannot downgrade or skip missing steps. Keep migrations deterministic; do not yield or call external services. The caller must bind each revision and migration snapshot to the same adapter/store/key from which it was read. Revisions are not globally unique and the API does not authenticate a snapshot's origin. Use trusted server code only. Application schema validation is separate from the serialization subset.

Pass the unchanged record from Read to Migrate. Apply edits inside the migration steps. Every atomic callback checks that the stored data still matches the original snapshot as well as its revision and schema. A mismatch returns `conflict` without writing. This check cannot distinguish identical snapshots from different keys, so callers still need to track the originating key.

## Data subset

Plain tables with string keys or contiguous positive integer indices, finite numbers, UTF-8 strings, booleans. No metatables, cycles, shared table identity, mixed/sparse arrays, non-serializable values. Empty tables have no array/map identity guarantee. Root must be a table. Conservative local limits: depth 32, 20,000 visited values and 200,000 raw key/value string bytes. These are not an exact encoded byte-size check; validate actual Roblox serialization and service limits separately.

## Roblox adapter example (review required)

Only use a dedicated Standard DataStore on the server. This illustrative adapter is not executed by automated tests or the Studio demo. For initial evaluation use an isolated test experience and a unique test store, never production keys. The callback returns existing metadata and associated user IDs for updates so they are not silently cleared. Supply trusted server-owned user IDs when initializing new player records if your application requires them.

```lua
local DataStoreService = game:GetService("DataStoreService")
local store = DataStoreService:GetDataStore("DraycePersistenceSandbox_v1")
local options = Instance.new("DataStoreGetOptions")
options.UseCache = false

local adapter = {
    read = function(key)
        return store:GetAsync(key, options)
    end,
    update = function(key, transform)
        return store:UpdateAsync(key, function(current, keyInfo)
            local candidate = transform(current)
            if candidate == nil then return nil end
            if keyInfo then
                return candidate, keyInfo:GetUserIds(), keyInfo:GetMetadata()
            end
            return candidate
        end)
    end,
}
```

This example intentionally performs no writes by itself. Integrators must verify the actual cancellation and return semantics of the backend, data-size constraints, request budgets, and privacy handling for their environment. An uncached read can reveal the current record, not necessarily prove authorship of a prior uncertain write.

## Isolated demo

The generated demo place runs the original purchase example and a memory-only persistence smoke test. Expected final lines include:

- [PASS] Persistence stale write rejected
- [PASS] Persistence migration
- [PASS] Persistence uncertain write reconciliation
- Drayce persistence mock demo passed

No API services need to be enabled. This does not exercise live DataStoreService, session lifecycle or multiplayer behavior.

## Recorded verification and contract review

On 2026-12-17 the owner ran the generated demo from [CI run 50103252016](https://github.com/Atif9988/Drayce-development/actions/runs/50103252016), artifact 17139796393, source commit `ad81b190d1d7f508ab854091034a228654d2bf4d`. The supplied server Output showed balances 80 and 70, the original package pass, all three persistence PASS messages and the final persistence mock demo pass. Exact Studio build and local file hash were not captured.

The experimental contract was reviewed against Roblox Creator Hub documentation on UpdateAsync callback cancellation/replay, uncached verification reads and uncertain write outcomes (references below). This is a documentation review, not a real service integration test. The injected backend must honor its contract; a malicious or defective adapter cannot be made safe by revision checks alone.

For a future live integration milestone, verify cancellation and actual returned values, metadata/user-ID preservation, UTF-8 and serialized-size limits, request budgets, backend errors, restart persistence and two-server conflicts in an isolated published test experience. For production player lifecycle additionally require fenced session ownership, ordered saves, shutdown and disconnect behavior, recovery, and purchase idempotency. Do not infer these guarantees from mock tests.

## Deliberate exclusions

The plain-record API has no session locks, lease renewal, autosave, player events, purchase idempotency, shutdown flush, retries or cross-key transactions yet. The caller must serialize requests per key and coordinate lifecycle. Optimistic revision checks reject stale snapshots but do not provide exclusive ownership or resolve conflicting player sessions. Do not use for purchase receipts or production economy until those requirements are independently addressed.

## References

- Roblox Data stores: https://create.roblox.com/docs/cloud-services/data-stores
- Error codes and limits: https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
- Caching and uncertain write verification: https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching
- Best practices: https://create.roblox.com/docs/cloud-services/data-stores/best-practices

Phase 7 defensive hardening: Create, Save and Migrate confirm the returned payload as well as the revision and schema against the detached proposal. An altered but structurally valid response is unknown, not a successful acknowledgement. A trusted adapter is still required; this check does not prove the backend committed what it returned.
