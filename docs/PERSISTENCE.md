# Persistence — experimental foundation

This module is in development. Do not replace production player data systems with it.

## Contract

A dedicated, server-owned key contains exactly {revision, schemaVersion, data}. A revision is a positive safe integer. Create only writes an absent key; Save only writes if both the stored revision and schema match the expected values. Every successful write advances revision by one. Never delete, reset or write these keys using another system: resetting revisions permits stale writers (ABA). A corrupt record is never silently replaced. This is not a transaction across multiple keys.

An injected adapter supplies read(key) and update(key, transform). The read operation must bypass caching for reconciliation. The update must be atomic, may invoke transform repeatedly with newer values, must cancel when it returns nil, and must return the committed value or nil on cancellation. Backend errors must throw. The transform is pure, non-yielding and has no external side effects. This module has no service access and no runtime dependency.

Statuses: ok (detached record), missing (read only), invalid (input or migration), conflict (revision/schema or existence mismatch), corrupt (stored format rejected), read_failed (backend read failed), unknown (write outcome cannot be confirmed). On unknown, halt writes for that key and reconcile with an uncached read; a failed call can have committed. Do not retry blindly, overwrite from defaults, or assume a refund is safe. A later read may not prove which writer committed. On conflict, reread and resolve intent explicitly.

Create(adapter, key, schemaVersion, data); Read(adapter, key); Save(adapter, key, expectedRevision, schemaVersion, data); Migrate(adapter, key, readRecord, targetSchema, steps). Migrations are explicit sequential pure transformations indexed by old schema version; each is applied to detached data before a conditional write. They cannot downgrade or skip missing steps. Keep migrations deterministic; do not yield or call external services.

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

## Deliberate exclusions

No session locks, lease renewal, autosave, player events, purchase idempotency, shutdown flush, retries or cross-key transactions yet. The caller must serialize requests per key and coordinate lifecycle. Optimistic revision checks reject stale snapshots but do not provide exclusive ownership or resolve conflicting player sessions. Do not use for purchase receipts or production economy until those requirements are independently addressed.

## References

- Roblox Data stores: https://create.roblox.com/docs/cloud-services/data-stores
- Error codes and limits: https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
- Caching and uncertain write verification: https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching
- Best practices: https://create.roblox.com/docs/cloud-services/data-stores/best-practices
