# Persistence — experimental foundation

This module is in development. Do not replace production player data systems with it.

## Contract

A dedicated, server-owned key contains exactly {revision, schemaVersion, data}. A revision is a positive safe integer. Create only writes an absent key; Save only writes if both the stored revision and schema match the expected values. Every successful write advances revision by one. Never delete, reset or write these keys using another system: resetting revisions permits stale writers (ABA). A corrupt record is never silently replaced. This is not a transaction across multiple keys.

An injected adapter supplies read(key) and update(key, transform). The read operation must bypass caching for reconciliation. The update must be atomic, may invoke transform repeatedly with newer values, must cancel when it returns nil, and must return the committed value or nil on cancellation. Backend errors must throw. The transform is pure, non-yielding and has no external side effects. This module has no service access and no runtime dependency.

Statuses: ok (detached record), missing (read only), invalid (input or migration), conflict (revision/schema or existence mismatch), corrupt (stored format rejected), read_failed (backend read failed), unknown (write outcome cannot be confirmed). On unknown, halt writes for that key and reconcile with an uncached read; a failed call can have committed. Do not retry blindly, overwrite from defaults, or assume a refund is safe. A later read may not prove which writer committed. On conflict, reread and resolve intent explicitly.

Create(adapter, key, schemaVersion, data); Read(adapter, key); Save(adapter, key, expectedRevision, schemaVersion, data); Migrate(adapter, key, readRecord, targetSchema, steps). Migrations are explicit sequential pure transformations indexed by old schema version; each is applied to detached data before a conditional write. They cannot downgrade or skip missing steps. Keep migrations deterministic; do not yield or call external services.

## Data subset

Plain tables with string keys or contiguous positive integer indices, finite numbers, UTF-8 strings, booleans. No metatables, cycles, shared table identity, mixed/sparse arrays, non-serializable values. Empty tables have no array/map identity guarantee. Root must be a table. Conservative local limits: depth 32, 20,000 visited values and 200,000 raw key/value string bytes. These are not an exact encoded byte-size check; validate actual Roblox serialization and service limits separately.

## Deliberate exclusions

No session locks, lease renewal, autosave, player events, purchase idempotency, shutdown flush, retries or cross-key transactions yet. The caller must serialize requests per key and coordinate lifecycle. Optimistic revision checks reject stale snapshots but do not provide exclusive ownership or resolve conflicting player sessions. Do not use for purchase receipts or production economy until those requirements are independently addressed.

## References

- Roblox Data stores: https://create.roblox.com/docs/cloud-services/data-stores
- Error codes and limits: https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
- Caching and uncertain write verification: https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching
- Best practices: https://create.roblox.com/docs/cloud-services/data-stores/best-practices
