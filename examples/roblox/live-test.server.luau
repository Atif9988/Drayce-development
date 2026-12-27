--!strict
-- Isolated Studio-only test. Disabled by default; never use production experiences.
local EXPECTED_UNIVERSE_ID = 0
local EXPECTED_PLACE_ID = 0
local TEST_ID = ""
local PHASE = "write" -- change to "read" for the second Studio session

local RunService = game:GetService("RunService")
if not RunService:IsStudio() or EXPECTED_UNIVERSE_ID <= 0 or EXPECTED_PLACE_ID <= 0
    or game.GameId ~= EXPECTED_UNIVERSE_ID or game.PlaceId ~= EXPECTED_PLACE_ID
    or #TEST_ID < 8 or #TEST_ID > 24 or not string.match(TEST_ID, "^[%w_-]+$")
    or (PHASE ~= "write" and PHASE ~= "read") then
    warn("Drayce live test disabled: configure only in a separate published private test experience")
    return
end

local P = require(script.Parent.DrayceDevelopment).Persistence
local S = P.Session
local store = game:GetService("DataStoreService"):GetDataStore("DrayceV05IsolatedTests_v1")
local http = game:GetService("HttpService")
local options = Instance.new("DataStoreGetOptions")
options.UseCache = false
local adapter = P.NewDataStoreAdapter(store, options)
local key = "session-" .. TEST_ID
local metadataKey = "metadata-" .. TEST_ID
local ttl = 120
local function newOwner(): string return http:GenerateGUID(false) end
local function requireStatus(result: any, expected: string, label: string): any
    assert(result.status == expected, label .. ": expected " .. expected .. ", got " .. tostring(result.status)
        .. "; stop and inspect before any further writes")
    return result.record
end

print("Drayce live test", PHASE, TEST_ID, "Universe", game.GameId, "Place", game.PlaceId)
if PHASE == "write" then
    requireStatus(S.Inspect(adapter, key), "missing", "fresh session key")
    assert(store:GetAsync(metadataKey, options) == nil, "Metadata key exists; use a fresh TEST_ID")
    local a = requireStatus(S.Acquire(adapter, key, newOwner(), os.time, ttl, 1, {Coins = 100}, true), "ok", "acquire")
    local h1 = assert(S.Handle(key, a))
    requireStatus(S.Acquire(adapter, key, newOwner(), os.time, ttl, 1, {}), "busy", "active lease cancellation")
    local afterCancel = requireStatus(S.Inspect(adapter, key), "ok", "inspect cancellation")
    assert(afterCancel.revision == a.revision and afterCancel.data.Coins == 100)
    print("[PASS] Live acquire and cancellation")
    local saved = requireStatus(S.Save(adapter, h1, os.time, ttl, {Coins = 80}), "ok", "save")
    local h2 = assert(S.Handle(key, saved))
    requireStatus(S.Save(adapter, h1, os.time, ttl, {}), "conflict", "stale revision")
    local renewed = requireStatus(S.Renew(adapter, h2, os.time, ttl), "ok", "renew")
    local oldHandle = assert(S.Handle(key, renewed))
    assert(renewed.lease and renewed.lease.expiresAt)
    local simulatedTime = renewed.lease.expiresAt
    local function advancedClock(): number return simulatedTime end
    -- Real backend, intentionally simulated time; not a real two-server test.
    local takeover = requireStatus(S.Acquire(adapter, key, newOwner(), advancedClock, ttl, 1, {}), "ok", "takeover")
    assert(takeover.data.Coins == 80)
    requireStatus(S.Save(adapter, oldHandle, advancedClock, ttl, {}), "lost", "stale owner")
    print("[PASS] Live save, renew and stale fencing (simulated clock)")
    local final = requireStatus(S.Release(adapter, assert(S.Handle(key, takeover)), advancedClock, {Coins = 70}), "ok", "release")
    assert(final.revision == 5 and final.lease == nil)
    local checked = requireStatus(S.Inspect(adapter, key), "ok", "uncached read")
    assert(checked.revision == 5 and checked.data.Coins == 70 and checked.lease == nil)
    print("[PASS] Live release and uncached read")

    -- Independent synthetic key, never a player record or actual user ID.
    store:UpdateAsync(metadataKey, function(old)
        assert(old == nil, "Metadata test key already exists")
        return {value = 1}, {}, {probe = TEST_ID}
    end)
    local result = adapter.update(metadataKey, function(old)
        assert(old.value == 1)
        return {value = 2}
    end)
    assert(result and result.value == 2)
    local persisted, info = store:GetAsync(metadataKey, options)
    assert(persisted.value == 2 and info and info:GetMetadata().probe == TEST_ID)
    print("[PASS] Live metadata preservation")
    print("Drayce live write phase passed; stop Studio and change PHASE to read")
else
    -- Read-only restart check, same isolated store and TEST_ID.
    local record = requireStatus(S.Inspect(adapter, key), "ok", "restart read")
    assert(record.revision == 5 and record.data.Coins == 70 and record.lease == nil)
    local persisted, info = store:GetAsync(metadataKey, options)
    assert(persisted and persisted.value == 2 and info and info:GetMetadata().probe == TEST_ID)
    print("[PASS] Live persisted data after restart: Coins=70 revision=5")
    print("[PASS] Live persisted metadata after restart")
    print("Drayce live read phase passed")
end
