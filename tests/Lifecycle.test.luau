--!strict
local P = require("../src/Utilities/Persistence")
local L = P.Lifecycle
-- The mock contains dynamic backend payloads. Read afresh after each yielding operation.
local function stored(records: {[string]: any}, key: string): any return records[key] end
local function replaceLatest(manager: any, key: string, data: {[any]: any}): string
    local _, _, token = manager.Get(key)
    return manager.Replace(key, data, token)
end

local function fixture(capacity: number?, concurrency: number?)
    local raw: {[string]: any} = {}
    local state = {now = 100, elapsed = 0, writes = 0, reads = 0, mode = "", readFailures = 0}
    local adapter: P.Adapter = {
        read = function(key)
            state.reads += 1
            if state.readFailures > 0 then state.readFailures -= 1; error("read failed") end
            return raw[key]
        end,
        update = function(key, transform)
            state.writes += 1
            if state.mode == "yield_before" then coroutine.yield() end
            if state.mode == "before" then error("before commit") end
            local value = transform(raw[key])
            if value ~= nil then raw[key] = value end
            if state.mode == "yield_after" then coroutine.yield() end
            if state.mode == "after" then error("after commit") end
            return value
        end,
    }
    local function clock() return state.now end
    local function elapsed() return state.elapsed end
    local manager = L.new({adapter = adapter, clock = clock, elapsed = elapsed, ttl = 30,
        safetyMargin = 5, saveInterval = 10, maxEntries = capacity or 8, maxInFlight = concurrency or 2})
    return manager, adapter, raw, state
end

local m, _, raw, s = fixture()
local initial = {Coins = 100}
assert(m.Open("p", "owner", 1, initial) == "ok")
initial.Coins = 999
assert(m.Open("p", "other", 1, {}) == "exists")
local status, data = m.Get("p")
assert(status == "ok" and data and data.Coins == 100)
data.Coins = 0
local _, again = m.Get("p")
assert(again and again.Coins == 100)
local cycle: any = {}; cycle.self = cycle
assert(replaceLatest(m, "p", cycle) == "invalid" and not m.Status("p").dirty)
local change = {Coins = 80}
assert(replaceLatest(m, "p", change) == "ok")
change.Coins = 0
assert(m.Step("p") == "idle" and s.writes == 1)
s.now = 110
assert(m.Step("p") == "ok" and stored(raw, "p").data.Coins == 80 and stored(raw, "p").revision == 2)
assert(not m.Status("p").dirty)
s.now = 120
assert(m.Step("p") == "ok" and stored(raw, "p").revision == 3 and stored(raw, "p").data.Coins == 80)
assert(stored(raw, "p").lease.expiresAt == 150)
assert(replaceLatest(m, "p", {Coins = 70}) == "ok")
assert(m.RequestClose("p") == "closing")
assert(replaceLatest(m, "p", {}) == "closing" and m.Get("p") == "closing")
assert(m.Step("p") == "closed" and stored(raw, "p").revision == 4 and stored(raw, "p").data.Coins == 70 and stored(raw, "p").lease == nil)
assert(m.Step("p") == "closed" and s.writes == 4)
assert(m.Forget("p"))
assert(m.Open("p", "fresh", 1, {Coins = 0}) == "ok")
local _, reopened = m.Get("p")
assert(reopened and reopened.Coins == 70)
assert(stored(raw, "p").lease.fence == 5)
print("[PASS] Lifecycle detached data, autosave, renewal and disconnect")

-- Disconnect during an in-flight acquisition must not expose defaults or reopen.
local n, _, nr, ns = fixture()
ns.mode = "yield_before"
local openResult = ""
local opening = coroutine.create(function() openResult = n.Open("p", "A", 1, {Coins = 10}) end)
assert(coroutine.resume(opening))
assert(coroutine.status(opening) == "suspended" and n.Status("p").busy)
assert(n.Open("p", "B", 1, {}) == "exists")
assert(n.Get("p") == "busy" and n.Step("p") == "busy")
assert(n.RequestClose("p") == "closing")
assert(n.Get("p") == "closing")
ns.mode = ""
assert(coroutine.resume(opening))
assert(openResult == "closing" and n.Get("p") == "closing")
assert(n.Step("p") == "closed" and stored(nr, "p").lease == nil and stored(nr, "p").data.Coins == 10)

-- Disconnect during a committed but unacknowledged save; serialize final release.
local q, _, qr, qs = fixture()
assert(q.Open("p", "A", 1, {Coins = 100}) == "ok")
assert(replaceLatest(q, "p", {Coins = 50}) == "ok")
qs.now = 110; qs.mode = "yield_after"
local saveResult = ""
local saving = coroutine.create(function() saveResult = q.Step("p") end)
assert(coroutine.resume(saving))
assert(coroutine.status(saving) == "suspended" and stored(qr, "p").data.Coins == 50)
assert(q.Step("p") == "busy" and replaceLatest(q, "p", {}) == "busy")
assert(q.RequestClose("p") == "closing")
qs.mode = ""
assert(coroutine.resume(saving))
assert(saveResult == "closing" and q.Get("p") == "closing")
assert(q.Step("p") == "closed" and stored(qr, "p").data.Coins == 50 and stored(qr, "p").revision == 3)
print("[PASS] Lifecycle overlapping operations and disconnect races")

-- Missed safety margin and clock rollback fail closed without another write.
local x, _, _, xs = fixture()
assert(x.Open("p", "A", 1, {}) == "ok")
xs.now = 125
assert(x.Get("p") == "failed" and x.Status("p").reason == "lease_margin")
assert(x.Step("p") == "failed" and xs.writes == 1)
local y, _, _, ys = fixture()
assert(y.Open("p", "A", 1, {}) == "ok")
ys.now = 99
assert(y.Get("p") == "failed" and y.Status("p").reason == "clock_invalid")
ys.now = 110
assert(y.Open("q", "B", 1, {}) == "clock_invalid" and ys.writes == 1)

-- No automatic retries on errors, including an actual committed unknown write.
for _, mode in {"before", "after"} do
    local z, _, zr, zs = fixture()
    assert(z.Open("p", "A", 1, {Coins = 100}) == "ok")
    assert(replaceLatest(z, "p", {Coins = 60}) == "ok")
    zs.now = 110; zs.mode = mode
    assert(z.Step("p") == "failed" and z.Status("p").reason == "unknown")
    assert(stored(zr, "p").data.Coins == (if mode == "after" then 60 else 100))
    assert(z.Get("p") == "failed")
    zs.mode = ""
    assert(z.Step("p") == "failed" and z.RequestClose("p") == "failed")
    assert(not z.Forget("p") and z.Open("p", "B", 1, {}) == "exists" and zs.writes == 2)
end
print("[PASS] Lifecycle failure quarantine, expiry and rollback")

-- Global capacity and shutdown barrier, including a yielding acquisition.
local h, _, hr, hs = fixture(2, 1)
assert(h.Open("a", "A", 1, {Coins = 9}) == "ok")
hs.mode = "yield_before"
local lateResult = ""
local late = coroutine.create(function() lateResult = h.Open("b", "B", 1, {}) end)
assert(coroutine.resume(late))
assert(h.Open("c", "C", 1, {}) == "capacity")
assert(h.BeginShutdown(20))
assert(not h.BeginShutdown(25))
assert(h.Open("c", "C", 1, {}) == "shutdown")
assert(h.Get("a") == "closing" and h.Step("a") == "capacity")
local pending = h.ShutdownStatus()
assert(#pending.pending == 2 and not pending.complete and not pending.expired)
hs.mode = ""
assert(coroutine.resume(late))
assert(lateResult == "closing")
assert(h.Step("a") == "closed" and h.Step("b") == "closed")
assert(stored(hr, "a").lease == nil and stored(hr, "b").lease == nil)
local completed = h.ShutdownStatus()
assert(completed.complete and #completed.failed == 0)
local j, _, _, js = fixture()
assert(j.Open("p", "A", 1, {}) == "ok")
js.now = 110; js.mode = "yield_after"
local stalled = coroutine.create(function() j.Step("p") end)
assert(coroutine.resume(stalled))
assert(j.BeginShutdown(2))
js.elapsed = 3
local expired = j.ShutdownStatus()
assert(expired.expired and not expired.complete and #expired.pending == 1)
js.mode = ""
assert(coroutine.resume(stalled))
assert(j.Status("p").state == "failed" and j.Status("p").reason == "shutdown_deadline")
assert(j.Step("p") == "failed" and js.writes == 2)
assert(#j.ShutdownStatus().failed == 1)
print("[PASS] Lifecycle shutdown admission, capacity and unresolved deadline")

-- Retry only diagnostic reads, with exact delays and no writes.
local _, adapter, _, rs = fixture()
rs.readFailures = 2
local delays: {number} = {}
local function elapsed() return rs.elapsed end
local function wait(n: number) table.insert(delays, n); rs.elapsed += n end
local read, attempts = L.InspectWithRetry(adapter, "missing", 4, elapsed, 20, wait)
assert(read.status == "missing" and attempts == 3 and #delays == 2 and delays[1] == 1 and delays[2] == 2 and rs.writes == 0)
rs.readFailures = 10
local failed, count = L.InspectWithRetry(adapter, "missing", 2, elapsed, 20, wait)
assert(failed.status == "read_failed" and count == 2)
local deadline, used = L.InspectWithRetry(adapter, "missing", 5, elapsed, 1, wait)
assert(deadline.status == "deadline" and used == 1 and rs.writes == 0)
print("[PASS] Lifecycle bounded diagnostic read retries")
-- Deferred host dispatch, bounded slots, fairness and late shutdown callback.
local pump, _, pr, ps = fixture(4, 1)
assert(pump.Open("a", "A", 1, {}) == "ok")
assert(pump.Open("b", "B", 1, {}) == "ok")
local jobs: {() -> ()} = {}
local function dispatch(work: () -> ()) table.insert(jobs, work) end
ps.now = 110
assert(pump.Pump(dispatch) == 1 and #jobs == 1)
assert(pump.Pump(dispatch) == 0 and ps.writes == 2)
assert(pump.Open("c", "C", 1, {}) == "capacity")
local first = assert(table.remove(jobs, 1))
first()
first() -- defensive at-most-once callback
assert(ps.writes == 3 and stored(pr, "a").revision == 2)
assert(pump.Pump(dispatch) == 1)
assert(table.remove(jobs, 1))()
assert(stored(pr, "b").revision == 2 and ps.writes == 4)
ps.now = 120
assert(pump.Pump(function() error("dispatch rejected") end) == 0)
assert(pump.Pump(dispatch) == 1)
assert(pump.BeginShutdown(1))
ps.elapsed = 2
assert(table.remove(jobs, 1))()
assert(ps.writes == 4 and pump.ShutdownStatus().expired)
assert(pump.Pump(dispatch) == 0)
print("[PASS] Lifecycle bounded dispatch and late shutdown callback")
-- Confirmed rejection frees capacity, even when close was requested mid-open.
local cap, ca, cr, cs = fixture(1, 1)
local function capClock() return cs.now end
for i = 1, 4 do
    local key = "busy-" .. i
    assert(P.Session.Acquire(ca, key, "external", capClock, 30, 1, {}).status == "ok")
    assert(cap.Open(key, "local-" .. i, 1, {}) == "busy")
    assert(cap.Status(key).state == "missing" and #cap.Keys() == 0)
end
assert(cap.Open("unrelated", "local", 1, {}) == "ok")
assert(cap.RequestClose("unrelated") == "closing" and cap.Step("unrelated") == "closed")
assert(cap.Forget("unrelated"))
cs.now = 130
assert(cap.Open("busy-1", "local-fresh", 1, {}) == "ok")
assert(cap.RequestClose("busy-1") == "closing" and cap.Step("busy-1") == "closed")
assert(cap.Forget("busy-1"))
cr.bad = {bad = true}
assert(cap.Open("bad", "local-bad", 1, {}) == "corrupt")
assert(#cap.Keys() == 0)
assert(P.Session.Acquire(ca, "other", "external", capClock, 30, 2, {}).status == "ok")
assert(cap.Open("other", "local-other", 1, {}) == "schema_conflict")
assert(#cap.Keys() == 0)
assert(P.Session.Acquire(ca, "busy-close", "external", capClock, 30, 1, {}).status == "ok")
cs.mode = "yield_before"
local rejection = ""
local blocked = coroutine.create(function() rejection = cap.Open("busy-close", "attempt", 1, {}) end)
assert(coroutine.resume(blocked))
assert(cap.RequestClose("busy-close") == "closing")
assert(cap.BeginShutdown(20))
cs.mode = ""
assert(coroutine.resume(blocked))
assert(rejection == "busy" and #cap.Keys() == 0 and cap.ShutdownStatus().complete)
-- An uncertain acquisition still occupies a quarantined slot.
local u, _, _, us = fixture(1, 1)
us.mode = "after"
assert(u.Open("unknown-open", "owner", 1, {}) == "failed")
us.mode = ""
assert(u.Status("unknown-open").reason == "unknown" and not u.Forget("unknown-open"))
assert(u.Open("unrelated", "owner2", 1, {}) == "capacity")
print("[PASS] Confirmed admission rejection frees slots; unknown acquisition quarantined")

-- Two detached edits from the same snapshot cannot silently overwrite each other.
local edits, _, er, es = fixture()
assert(edits.Open("p", "owner", 1, {Coins = 100, Gems = 0}) == "ok")
local _, da, ta = edits.Get("p")
local _, db, tb = edits.Get("p")
assert(da and db and ta and tb and ta == tb)
da.Coins = 80
db.Gems = 2
assert(edits.Replace("p", da, ta) == "ok")
assert(edits.Replace("p", db, tb) == "conflict")
assert(edits.Replace("p", db, nil) == "conflict")
local _, merged, freshToken = edits.Get("p")
assert(merged and freshToken and merged.Coins == 80 and merged.Gems == 0)
merged.Gems = 2
assert(edits.Replace("p", merged, freshToken) == "ok")
es.now = 110
assert(edits.Step("p") == "ok")
assert(stored(er, "p").data.Coins == 80 and stored(er, "p").data.Gems == 2)
local _, beforeClose, oldToken = edits.Get("p")
assert(beforeClose and oldToken)
assert(edits.RequestClose("p") == "closing" and edits.Step("p") == "closed" and edits.Forget("p"))
assert(edits.Open("p", "new-owner", 1, {}) == "ok")
assert(edits.Replace("p", beforeClose, oldToken) == "conflict")
assert(edits.Open("other", "other-owner", 1, {}) == "ok")
local _, otherData, otherToken = edits.Get("other")
assert(otherData and otherToken)
assert(edits.Replace("p", otherData, otherToken) == "conflict")
print("[PASS] Snapshot edit conflicts and stale tokens across reopen/key rejected")
-- Closing is transitional. A completed release or a failed release must stay observable.
for _, mode in {"", "after"} do
    local manager, _, _, state = fixture()
    assert(manager.Open("exit", "owner", 1, {}) == "ok")
    local _, _, token = manager.Get("exit")
    assert(manager.BeginShutdown(20))
    assert(manager.Get("exit") == "closing")
    state.mode = mode
    local terminal = if mode == "" then "closed" else "failed"
    assert(manager.Step("exit") == terminal)
    assert(manager.Status("exit").state == terminal)
    local result, snapshot, nextToken = manager.Get("exit")
    assert(result == terminal and snapshot == nil and nextToken == nil)
    assert(manager.Replace("exit", {}, token) == terminal)
    assert(state.writes == 2)
end
-- At the revision ceiling a due autosave must persist the edit and retire the lease.
do
    local manager, _, records, state = fixture(1, 1)
    local max = 9007199254740991
    records.near = {format = "session-v1", revision = max - 2, schemaVersion = 1, data = {Coins = 50}}
    assert(manager.Open("near", "owner", 1, {}) == "ok")
    assert(replaceLatest(manager, "near", {Coins = 60}) == "ok")
    state.now = 110
    assert(manager.Step("near") == "closed")
    local final = stored(records, "near")
    assert(final.revision == max and final.lease == nil and final.data.Coins == 60)
    assert(manager.Forget("near"))
    assert(manager.Open("near", "other", 1, {}) == "exhausted" and #manager.Keys() == 0)
end
print("All lifecycle tests passed!")
