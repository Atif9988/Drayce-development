--!strict
local P = require("../src/Utilities/Persistence")
local S = P.Session
local records: {[string]: any} = {}
local now = 100
local function clock() return now end
local mode = "normal"
local adapter: P.Adapter = {
    read = function(k) return records[k] end,
    update = function(k, transform)
        if mode == "before" then error("before") end
        local nextValue = transform(records[k])
        if mode == "replay" then nextValue = transform(records[k]) end
        if mode == "expire" then
            now += 60
            nextValue = transform(records[k])
        end
        if nextValue == nil then return nil end
        records[k] = nextValue
        if mode == "after" then error("after") end
        if mode == "wrong" then
            return {format = "session-v1", revision = nextValue.revision, schemaVersion = nextValue.schemaVersion, data = {Coins = -1}, lease = nextValue.lease}
        end
        return nextValue
    end,
}
local a = S.Acquire(adapter, "player", "server-A", clock, 30, 1, {Coins = 100})
assert(a.status == "ok" and a.record and a.record.lease and a.record.lease.fence == 1)
local h1 = S.Handle("player", a.record)
assert(h1)
assert(S.Acquire(adapter, "player", "server-B", clock, 30, 1, {}).status == "busy")
assert(S.Acquire(adapter, "player", "server-A", clock, 30, 1, {}).status == "busy")
assert(P.Read(adapter, "player").status == "corrupt")
assert(P.Save(adapter, "player", 1, 1, {}).status == "corrupt")
mode = "replay"
local saved = S.Save(adapter, h1, clock, 30, {Coins = 80})
assert(saved.status == "ok" and saved.record and saved.record.revision == 2)
saved.record.data.Coins = 999
assert(records.player.data.Coins == 80)
assert(S.Save(adapter, h1, clock, 30, {}).status == "conflict")
local h2 = S.Handle("player", saved.record)
assert(h2)
mode = "normal"
now = 110
local renewed = S.Renew(adapter, h2, clock, 30)
assert(renewed.record and renewed.record.lease and renewed.record.lease.expiresAt == 140)
local h3 = S.Handle("player", renewed.record)
assert(h3)
now = 140
assert(S.Save(adapter, h3, clock, 30, {}).status == "lost")
local b = S.Acquire(adapter, "player", "server-B", clock, 30, 1, {Coins = 0})
assert(b.status == "ok" and b.record and b.record.lease and b.record.lease.fence == 4 and b.record.data.Coins == 80)
local hb = S.Handle("player", b.record)
assert(hb)
assert(S.Release(adapter, h3, clock, {}).status == "lost")
assert(S.Renew(adapter, h3, clock, 30).status == "lost")
local released = S.Release(adapter, hb, clock, {Coins = 70})
assert(released.status == "ok" and released.record and released.record.lease == nil)
assert(P.Read(adapter, "player").status == "corrupt")
assert(S.Acquire(adapter, "player", "server-C", clock, 30, 2, {}).status == "schema_conflict")
local c = S.Acquire(adapter, "player", "server-C", clock, 30, 1, {})
assert(c.record and c.record.data.Coins == 70)
local hc = S.Handle("player", c.record)
assert(hc)
mode = "after"
assert(S.Save(adapter, hc, clock, 30, {Coins = 60}).status == "unknown")
mode = "normal"
local inspected = S.Inspect(adapter, "player")
assert(inspected.record and inspected.record.data.Coins == 60)
assert(S.Save(adapter, hc, clock, 30, {}).status == "conflict")
local d = S.Acquire(adapter, "race", "owner", clock, 30, 1, {})
assert(d.record)
local hd = S.Handle("race", d.record)
assert(hd)
mode = "expire"
assert(S.Save(adapter, hd, clock, 30, {}).status == "lost")
assert(records.race.revision == 1)
mode = "before"
assert(S.Acquire(adapter, "no-write", "owner", clock, 30, 1, {}).status == "unknown")
assert(records["no-write"] == nil)
mode = "wrong"
assert(S.Acquire(adapter, "wrong-response", "owner", clock, 30, 1, {}).status == "unknown")
mode = "normal"
records.corrupt = {format = "session-v1", revision = 1, schemaVersion = 1, data = {}, lease = {owner = "x", fence = 2, expiresAt = 100}}
assert(S.Acquire(adapter, "corrupt", "owner", clock, 30, 1, {}).status == "corrupt")
assert(S.Acquire(adapter, "invalid", "owner", clock, 3601, 1, {}).status == "invalid")
assert(S.Acquire(adapter, "invalid", "owner", function() return 0/0 end, 30, 1, {}).status == "unknown")
assert(records.invalid == nil)
-- A lease must leave room for its final write. Only Release can use the last revision.
do
    local max = 9007199254740991
    records.full = {format = "session-v1", revision = max - 1, schemaVersion = 1, data = {Coins = 50}}
    assert(S.Acquire(adapter, "full", "A", clock, 30, 1, {}).status == "exhausted")
    assert(records.full.lease == nil and records.full.revision == max - 1)
    records.near = {format = "session-v1", revision = max - 2, schemaVersion = 1, data = {}}
    local last = S.Acquire(adapter, "near", "B", clock, 30, 1, {})
    assert(last.record and last.record.revision == max - 1)
    local handle = assert(S.Handle("near", last.record))
    assert(S.Renew(adapter, handle, clock, 30).status == "exhausted")
    assert(S.Save(adapter, handle, clock, 30, {}).status == "exhausted")
    local done = S.Release(adapter, handle, clock, {Coins = 70})
    assert(done.record and done.record.lease == nil and done.record.revision == max and done.record.data.Coins == 70)
end
-- Atomic create-only acquisition protects the legacy synthetic live harness.
local firstFresh = S.Acquire(adapter, "fresh-only", "owner", clock, 30, 1, {Coins = 100}, true)
assert(firstFresh.status == "ok" and firstFresh.record)
local freshHandle = assert(S.Handle("fresh-only", firstFresh.record))
assert(S.Release(adapter, freshHandle, clock, {Coins = 70}).status == "ok")
assert(S.Acquire(adapter, "fresh-only", "another", clock, 30, 1, {}, true).status == "exists")
local preservedFresh = S.Inspect(adapter, "fresh-only")
assert(preservedFresh.record and preservedFresh.record.revision == 2 and preservedFresh.record.data.Coins == 70)
local racedRecord: any = nil
local raceAdapter: P.Adapter = {
    read = function(_key) return nil end, -- stale preflight
    update = function(_key, transform)
        assert(transform(nil) ~= nil) -- first callback sees absence
        racedRecord = {format = "session-v1", revision = 5, schemaVersion = 1, data = {Coins = 70}}
        local candidate = transform(racedRecord) -- another writer wins before replay
        if candidate ~= nil then racedRecord = candidate end
        return candidate
    end,
}
assert(S.Inspect(raceAdapter, "fresh-only-race").status == "missing")
assert(S.Acquire(raceAdapter, "fresh-only-race", "race-owner", clock, 30, 1, {}, true).status == "exists")
assert(racedRecord.revision == 5 and racedRecord.data.Coins == 70 and racedRecord.lease == nil)
print("[PASS] Create-only acquisition rejects existing records and callback replay races")
print("All session fencing tests passed!")

-- Mock Roblox method contract: metadata/IDs, uncached reads, cancellation replay.
local raw: any = {value = 5}
local info = {GetUserIds = function() return {42} end, GetMetadata = function() return {tag = "keep"} end}
local options = {UseCache = false}
local replay = false
local preserved = false
local store = {}
function store:GetAsync(_key: string, opts: any): any
    assert(opts == options and not opts.UseCache)
    return raw
end
function store:UpdateAsync(_key: string, cb: any): any
    local value, ids, metadata = cb(raw, info)
    if replay then value, ids, metadata = cb(raw, info) end
    if value == nil then return raw end -- normalize a successful cancellation
    preserved = ids[1] == 42 and metadata.tag == "keep"
    raw = value
    return raw
end
local bridge = P.NewDataStoreAdapter(store, options)
assert(bridge.read("k").value == 5)
assert(bridge.update("k", function() return nil end) == nil)
assert(raw.value == 5)
replay = true
assert(bridge.update("k", function(old) return {value = old.value + 1} end).value == 6)
assert(preserved)
options.UseCache = true
assert(not pcall(bridge.read, "k"))
print("All DataStore adapter contract tests passed!")
