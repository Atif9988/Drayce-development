--!strict
-- Run the demo place on a server, not in a production experience.
local Toolkit = require(script.Parent.DrayceDevelopment)
local wallet = Toolkit.ResourceManager.new({Coins = 100})
local clock = 0
local limiter = Toolkit.RateLimiter.new(2, 1, function() return clock end)
local changed = Toolkit.Signal.new()
local notifications = 0
local connection = changed:Connect(function(balance)
    notifications += 1
    print("Balance:", balance)
end)
local schema = {quantity = {kind = "number", required = true, integer = true, min = 1, max = 5}}
-- Prices and the key belong to the server. This is a local simulation, not a RemoteEvent handler.
local function purchase(key: number, request: any): boolean
    if not limiter:Allow(key) then return false end
    if not Toolkit.DataValidator.Validate(request, schema, {rejectUnknown = true}) then return false end
    if not wallet:Spend({Coins = request.quantity * 10}) then return false end
    changed:Fire(wallet:Get("Coins"))
    return true
end
assert(purchase(1, {quantity = 2}))
assert(not purchase(1, {quantity = -1}))
assert(not purchase(1, {quantity = 1}))
clock = 1
assert(purchase(1, {quantity = 1}))
assert(wallet:Get("Coins") == 70 and notifications == 2)
local snapshot = Toolkit.TableUtils.DeepCopy(wallet:GetAll())
snapshot.Coins = 0
assert(wallet:Get("Coins") == 70)
local ok, result = Toolkit.Retry.Run(function() return wallet:Get("Coins") end, 2)
assert(ok and result == 70)
connection:Disconnect()
print("Drayce package demo passed")

-- Persistence smoke uses memory only: no DataStoreService or live player data.
local Persistence = Toolkit.Persistence
local stored: {[string]: any} = {}
local failAfterCommit = false
local adapter = {
    read = function(key: string) return stored[key] end,
    update = function(key: string, transform: (any) -> any)
        local candidate = transform(stored[key])
        if candidate == nil then return nil end
        stored[key] = candidate
        if failAfterCommit then error("simulated lost response") end
        return candidate
    end,
}
local key = "demo-player"
local created = Persistence.Create(adapter, key, 1, {Coins = 100})
assert(created.status == "ok" and created.record and created.record.revision == 1)
local saved = Persistence.Save(adapter, key, 1, 1, {Coins = 80})
assert(saved.status == "ok" and saved.record and saved.record.revision == 2)
assert(Persistence.Save(adapter, key, 1, 1, {Coins = 0}).status == "conflict")
print("[PASS] Persistence stale write rejected")
local read = Persistence.Read(adapter, key)
assert(read.record)
local migrated = Persistence.Migrate(adapter, key, read.record, 2, {
    [1] = function(data) data.Gems = 0; return data end,
})
assert(migrated.status == "ok" and migrated.record and migrated.record.schemaVersion == 2 and migrated.record.revision == 3)
print("[PASS] Persistence migration")
failAfterCommit = true
assert(Persistence.Save(adapter, key, 3, 2, {Coins = 70, Gems = 0}).status == "unknown")
failAfterCommit = false
local recovered = Persistence.Read(adapter, key)
assert(recovered.record and recovered.record.revision == 4 and recovered.record.data.Coins == 70)
assert(Persistence.Save(adapter, key, 3, 2, {}).status == "conflict")
print("[PASS] Persistence uncertain write reconciliation")
print("Drayce persistence mock demo passed")

-- Session integration smoke uses the same memory-only adapter and a fake clock.
local Session = Persistence.Session
local leaseClock = 100
local function unixClock() return leaseClock end
local acquired = Session.Acquire(adapter, "session-demo", "server-A", unixClock, 30, 1, {Coins = 100})
assert(acquired.status == "ok" and acquired.record)
local first = Session.Handle("session-demo", acquired.record)
assert(first)
assert(Session.Acquire(adapter, "session-demo", "server-B", unixClock, 30, 1, {}).status == "busy")
local firstSave = Session.Save(adapter, first, unixClock, 30, {Coins = 80})
assert(firstSave.status == "ok" and firstSave.record)
local oldHandle = Session.Handle("session-demo", firstSave.record)
assert(oldHandle)
print("[PASS] Session ownership and save")
leaseClock = 130
local takeover = Session.Acquire(adapter, "session-demo", "server-B", unixClock, 30, 1, {})
assert(takeover.status == "ok" and takeover.record and takeover.record.data.Coins == 80)
assert(Session.Save(adapter, oldHandle, unixClock, 30, {}).status == "lost")
local nextHandle = Session.Handle("session-demo", takeover.record)
assert(nextHandle)
print("[PASS] Expired lease takeover and stale owner fencing")
local final = Session.Release(adapter, nextHandle, unixClock, {Coins = 70})
assert(final.status == "ok" and final.record and final.record.lease == nil)
local reopened = Session.Acquire(adapter, "session-demo", "server-C", unixClock, 30, 1, {})
assert(reopened.record and reopened.record.data.Coins == 70)
print("[PASS] Session release and reopen")
print("Drayce session mock demo passed")

-- Lifecycle smoke: fake clock, memory adapter; no production player data.
local lifecycleNow = 100
local lifecycle = Persistence.Lifecycle.new({adapter = adapter, clock = function() return lifecycleNow end,
    elapsed = function() return lifecycleNow - 100 end, ttl = 30, safetyMargin = 5, saveInterval = 10,
    maxEntries = 4, maxInFlight = 2})
local function replaceLatest(key: string, data: {[any]: any}): string
    local _, _, token = lifecycle.Get(key)
    return lifecycle.Replace(key, data, token)
end
assert(lifecycle.Open("lifecycle-demo", "lifecycle-owner", 1, {Coins = 100}) == "ok")
assert(replaceLatest("lifecycle-demo", {Coins = 80}) == "ok")
assert(lifecycle.Step("lifecycle-demo") == "idle")
lifecycleNow = 110
assert(lifecycle.Step("lifecycle-demo") == "ok" and stored["lifecycle-demo"].data.Coins == 80)
lifecycleNow = 120
assert(lifecycle.Step("lifecycle-demo") == "ok" and stored["lifecycle-demo"].lease.expiresAt == 150)
print("[PASS] Lifecycle autosave and lease renewal")
assert(replaceLatest("lifecycle-demo", {Coins = 70}) == "ok")
assert(lifecycle.RequestClose("lifecycle-demo") == "closing")
assert(lifecycle.Get("lifecycle-demo") == "closing")
assert(lifecycle.Step("lifecycle-demo") == "closed")
assert(stored["lifecycle-demo"].data.Coins == 70 and stored["lifecycle-demo"].lease == nil)
print("[PASS] Lifecycle disconnect and final release")
assert(lifecycle.Open("lifecycle-failure", "failure-owner", 1, {Coins = 100}) == "ok")
assert(replaceLatest("lifecycle-failure", {Coins = 60}) == "ok")
lifecycleNow = 130
failAfterCommit = true
assert(lifecycle.Step("lifecycle-failure") == "failed")
failAfterCommit = false
assert(lifecycle.Status("lifecycle-failure").reason == "unknown" and lifecycle.Step("lifecycle-failure") == "failed")
assert(stored["lifecycle-failure"].data.Coins == 60)
print("[PASS] Lifecycle uncertain write quarantine")
assert(lifecycle.Open("lifecycle-shutdown", "shutdown-owner", 1, {Coins = 20}) == "ok")
assert(lifecycle.BeginShutdown(20))
assert(lifecycle.Open("new-player", "new-owner", 1, {}) == "shutdown")
assert(lifecycle.Step("lifecycle-shutdown") == "closed")
local shutdown = lifecycle.ShutdownStatus()
assert(shutdown.complete and #shutdown.failed == 1)
print("[PASS] Lifecycle shutdown admission and failure reporting")
print("Drayce lifecycle mock demo passed")
