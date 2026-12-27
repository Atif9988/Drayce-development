--!strict
-- Isolated synthetic live test; deliberately unarmed by default.
local EXPECTED_UNIVERSE_ID = 0
local EXPECTED_PLACE_ID = 0
local TEST_ID = ""
local PHASE = "write"

local RunService = game:GetService("RunService")
if not RunService:IsStudio() or EXPECTED_UNIVERSE_ID <= 0 or EXPECTED_PLACE_ID <= 0
    or game.GameId ~= EXPECTED_UNIVERSE_ID or game.PlaceId ~= EXPECTED_PLACE_ID
    or #TEST_ID < 8 or #TEST_ID > 24 or not string.match(TEST_ID, "^[%w_-]+$")
    or (PHASE ~= "write" and PHASE ~= "read") then
    warn("Live lifecycle test disabled: use only an isolated private sandbox")
    return
end
local Players = game:GetService("Players")
local P = require(script.Parent.DrayceDevelopment).Persistence
local options = Instance.new("DataStoreGetOptions")
options.UseCache = false
local store = game:GetService("DataStoreService"):GetDataStore("DrayceV05LifecycleSandbox_v1")
local adapter = P.NewDataStoreAdapter(store, options)
local key = "lifecycle-" .. TEST_ID
print("Drayce live lifecycle", PHASE, TEST_ID, "Universe", game.GameId, "Place", game.PlaceId)

if PHASE == "read" then
    local result = P.Session.Inspect(adapter, key)
    assert(result.status == "ok" and result.record, "Read did not confirm the record")
    local record = result.record
    assert(record.data.Coins == 70 and record.data.stage == "final" and record.revision >= 4 and record.lease == nil,
        "Unexpected final record; stop and inspect without writing")
    print("[PASS] Live lifecycle restart read: Coins=70 revision=" .. record.revision .. " no lease")
    print("Drayce live lifecycle read passed")
    return
end

-- The atomic first acquisition must find a fresh synthetic key, even if the
-- service replays its callback. Never overwrite a previously used test record.
local fresh = true
local guarded = {
    read = adapter.read,
    update = function(k: string, transform: (any) -> any): any
        assert(k == key, "Unexpected key")
        return adapter.update(k, function(raw: any): any
            if fresh then assert(raw == nil, "Test ID already used") end
            return transform(raw)
        end)
    end,
}
local manager = P.Lifecycle.new({adapter = guarded, clock = os.time, elapsed = time,
    ttl = 120, safetyMargin = 20, saveInterval = 10, maxEntries = 1, maxInFlight = 1})
local owner = game:GetService("HttpService"):GenerateGUID(false)
local player: Player? = nil
local started = false
local stopping = false
local closeRequested = false
local ready = false
local finalPrepared = false
local autosaveRevision: number? = nil
local autosaveExpiry = 0
local failed = false
local function stopOnFailure(reason: string)
    failed = true
    stopping = true
    warn("Live lifecycle test FAILED; stop without reusing test ID:", reason)
end
local function dispatch(work: () -> ())
    task.spawn(work)
end
local function onAdded(p: Player)
    if started or stopping or p.Parent ~= Players then return end
    started = true
    player = p
    local opened = manager.Open(key, owner, 1, {Coins = 100, stage = "initial"})
    if opened ~= "ok" then
        stopOnFailure("open: " .. opened)
        return
    end
    fresh = false
    local _, _, token = manager.Get(key)
    if manager.Replace(key, {Coins = 80, stage = "autosaved"}, token) ~= "ok" then
        stopOnFailure("initial change rejected")
        return
    end
    print("[PASS] Live lifecycle PlayerAdded acquired synthetic record")
end
local function prepareClose()
    if closeRequested then return end
    closeRequested = true
    stopping = true
    if not ready or failed then
        stopOnFailure("closed before ready or after an error")
        manager.RequestClose(key)
        return
    end
    -- Only prepare final data after autosave and renewal, with no in-flight write.
    -- A race is a test failure, not a reason to retry or fake success.
    local status = manager.Status(key)
    local _, _, token = manager.Get(key)
    if status.state ~= "active" or status.busy or manager.Replace(key, {Coins = 70, stage = "final"}, token) ~= "ok" then
        stopOnFailure("final snapshot not safely admitted")
        manager.RequestClose(key)
        return
    end
    finalPrepared = true
    manager.RequestClose(key)
    print("[PASS] Live lifecycle final snapshot prepared; close requested")
end
Players.PlayerAdded:Connect(onAdded)
Players.PlayerRemoving:Connect(function(p)
    if p ~= player then return end
    print("Live lifecycle PlayerRemoving")
    prepareClose()
    if not failed then manager.Pump(dispatch) end
end)
game:BindToClose(function()
    prepareClose()
    manager.BeginShutdown(20)
    while true do
        local report = manager.ShutdownStatus()
        if report.complete or report.expired or failed then
            local status = manager.Status(key)
            print("Live lifecycle BindToClose: pending=", #report.pending, "failed=", #report.failed, "state=", status.state)
            if not failed and finalPrepared and status.state == "closed" and report.complete and #report.failed == 0 then
                print("Drayce live lifecycle write passed; confirm with fresh read phase")
            else
                warn("Live lifecycle write NOT confirmed; do not retry with this ID")
            end
            break
        end
        manager.Pump(dispatch)
        task.wait(0.1)
    end
end)
for _, p in Players:GetPlayers() do task.spawn(onAdded, p) end
task.spawn(function()
    local deadline = time() + 180
    while not stopping do
        if not ready and time() >= deadline then stopOnFailure("readiness deadline"); break end
        manager.Pump(dispatch)
        local status = manager.Status(key)
        if status.state == "failed" then stopOnFailure(tostring(status.reason)); break end
        if status.state == "active" and not status.busy and not status.dirty and status.revision then
            if not autosaveRevision and status.revision == 2 then
                local result = P.Session.Inspect(adapter, key)
                if result.status ~= "ok" or not result.record or result.record.revision ~= 2
                    or result.record.data.Coins ~= 80 or result.record.data.stage ~= "autosaved"
                    or not result.record.lease or result.record.lease.owner ~= owner then
                    stopOnFailure("autosave not independently confirmed"); break
                end
                if stopping then break end
                autosaveRevision = 2
                autosaveExpiry = result.record.lease.expiresAt
                print("[PASS] Live lifecycle autosave: Coins=80 revision=2")
            elseif autosaveRevision and not ready and status.revision >= 3 then
                local result = P.Session.Inspect(adapter, key)
                if result.status ~= "ok" or not result.record or result.record.revision ~= status.revision
                    or result.record.data.Coins ~= 80 or not result.record.lease
                    or result.record.lease.owner ~= owner or result.record.lease.expiresAt <= autosaveExpiry then
                    stopOnFailure("renewal not independently confirmed"); break
                end
                if stopping then break end
                ready = true
                print("[PASS] Live lifecycle renewal: Coins=80 revision=" .. result.record.revision)
                print("Drayce live lifecycle READY; stop Play now")
            end
        end
        task.wait(0.25)
    end
end)
