# API reference

All utilities are dependency-free Luau ModuleScripts. The examples use Roblox-style imports; for standalone Luau use relative paths as in the test files. See the [packaging guide](PACKAGING.md) for the Roblox package entry point introduced in v0.3.0; check GitHub Releases for publication status.

## TableUtils

- `DeepCopy(source)`: returns a new graph of plain tables, copying table keys and values while preserving cycles and shared references. Non-table values are returned unchanged. Metatables and frozen status are not copied; Instances and other non-table objects are shared, not cloned. Uses an iterative traversal, with time and memory proportional to the reachable table graph and entries.
- `Count(table)`: counts all entries, including sparse and dictionary keys.
- `IsEmpty(table)`: true if there are no entries.

```lua
local TableUtils = require(script.Parent.TableUtils)
local state = {inventory = {wood = 5}}
local snapshot = TableUtils.DeepCopy(state)
snapshot.inventory.wood = 1
assert(state.inventory.wood == 5)
```

## Signal

- `Signal.new()` creates a synchronous signal.
- `signal:Connect(callback)` returns a connection with idempotent `Disconnect()`.
- `signal:Fire(...)` calls connected listeners in insertion order, using a snapshot. New listeners wait until the next Fire invocation; listeners removed before their turn are skipped. Nested Fire calls take their own snapshot. Callbacks run in the caller's context and may yield, so design for reentrancy.
- `signal:DisconnectAll()` removes all listeners and releases stored callback references.
- Errors intentionally propagate and stop the current dispatch; wrap a callback yourself if isolation is needed. Fire is O(n) in current listeners and allocates a snapshot; disconnect searches the list.

```lua
local Signal = require(script.Parent.Signal)
local changed = Signal.new()
local connection = changed:Connect(function(value)
    print(value)
end)
changed:Fire(42)
connection:Disconnect()
```

## RateLimiter

- `RateLimiter.new(capacity, refillRate, clock?)`: capacity between 1 and 2^53 - 1, refillRate positive finite tokens per second, optional finite seconds clock (default os.clock). Backward clock readings are clamped to the latest observed time. Use a monotonic elapsed-seconds clock suitable for the host.
- `limiter:Allow(key)`: consumes one token if available. Keys must be strings or finite numbers. Each new key starts full. Invalid keys or clock values raise errors before mutating a bucket.
- `limiter:PruneIdle(minIdleSeconds)`: returns the count of deleted buckets that have been idle at least the threshold and are fully refilled. Call periodically from application-owned maintenance; the library does not start background tasks. O(n) scan. Failed Allow calls count as activity.
- `limiter:Reset(key)` and `Clear()` forget buckets and therefore restore capacity on later use. Never let clients trigger these functions.

```lua
local RateLimiter = require(script.Parent.RateLimiter)
local limiter = RateLimiter.new(5, 2)
-- On the server: derive the key from authenticated player identity.
if limiter:Allow(player.UserId) then
    -- Independently authorize and validate the requested action.
end
-- Periodically, or when managing server lifecycle:
limiter:PruneIdle(60)
```

Use trusted, bounded-cardinality keys (e.g. server-known player IDs). Idle pruning is not a hard cap against arbitrary attacker-controlled unique keys; do not use a client-provided string as an unlimited key. Reset on departure only if granting a fresh bucket on rejoin is acceptable.

## Retry

- `Retry.Run(operation, maxAttempts, onRetry?, options?)` returns `success, firstResultOrError, attempts`.
- Only thrown errors count as failures. False and nil returns count as successful. Only the first return value is preserved.
- Optional `options.shouldRetry(attempt, error)` can stop retrying. It runs before the retry hook, only when another attempt is available.
- `onRetry(attempt, error)` runs before another attempt; use it to implement application-owned waiting/backoff. There is no default delay or scheduler. Errors in the hook or predicate propagate. Keep maxAttempts small; make retryable operations idempotent, and avoid retrying permanent failures.

```lua
local Retry = require(script.Parent.Retry)
local ok, value, attempts = Retry.Run(function()
    return loadFromService()
end, 3, function(attempt)
    task.wait(math.min(2 ^ (attempt - 1), 4))
end)
```

The example uses Roblox's task.wait; the module itself has no Roblox dependency. Supply a suitable wait hook for the host.

## DataValidator

- `Validate(data, schema, options?)` returns a boolean and a sorted array of errors.
- Schema is a flat dictionary of string field names to rules. `kind` is a nonempty typeof name; optional `required` and `integer` are booleans, and `min/max` must be finite ordered number bounds for numeric rules. Malformed rules return false. Unknown typeof names will not match actual values; Roblox-specific kinds can be supplied in Studio.
- Optional `{rejectUnknown = true}` rejects additional fields, including non-string keys. Default is permissive for compatibility. Only raw data fields are inspected; metatable-backed values do not satisfy required fields.
- Numeric values must be finite. This is not recursive validation, sanitization, authorization, or data copying; validate nested objects explicitly and construct trusted output yourself.

```lua
local DataValidator = require(script.Parent.DataValidator)
local valid, errors = DataValidator.Validate({amount = 4}, {
    amount = {kind = "number", required = true, min = 1, max = 10, integer = true},
}, {rejectUnknown = true})
assert(valid, table.concat(errors, ", "))
```

## ResourceManager

- `ResourceManager.new(initial?)` initializes an in-memory map of resource names to nonnegative integer balances.
- Resource names must be strings. Invalid initial balances, non-table initial values and non-string names in initialization, `Get` or `Add` raise an error.
- `Get(name)` returns the balance, or 0 if missing.
- `Add(name, amount)` returns the updated balance. Amount and resulting balance must be within 0 through 2^53 - 1; invalid additions throw before mutation.
- `CanAfford(cost)` returns whether every cost is valid and affordable.
- `CanAfford` and `Spend` return false for a non-table cost, a non-string key or any invalid or unaffordable amount. `Spend` checks the entire cost before deducting and returns true on success. Zero costs do not create missing balances.
- `GetAll()` returns a shallow copy of the numeric balances.

```lua
local ResourceManager = require(script.Parent.ResourceManager)
local wallet = ResourceManager.new({Coins = 100})
assert(wallet:Spend({Coins = 20}))
assert(wallet:Get("Coins") == 80)
```

Keep balances and price definitions on the server. This utility is not a persistence or distributed transaction system. Use trusted string keys and plain tables for costs. It does not authorize purchases or prevent duplicate requests on its own.

## Persistence (experimental, v0.4.0)

See [design and safety boundaries](PERSISTENCE.md) for the injected adapter, status contract, revision-checked Create/Read/Save operations and explicit Migrate operation. Not production player data management; no session ownership or automatic writes.

## Persistence.Session (experimental, v0.5.0)

See [session contracts](SESSIONS.md) for Acquire, Save, Renew, Release, Inspect, Handle and NewDataStoreAdapter. Session-v1 keys are separate from v0.4 plain keys.

## Persistence.Lifecycle (experimental, v0.5.0)

See [lifecycle coordinator](LIFECYCLE.md) for Open, Get, Replace, Step, Pump, RequestClose, Status, Keys, Forget, BeginShutdown, ShutdownStatus and diagnostic InspectWithRetry. Requires host scheduling; no automatic write retry or production readiness claim.
