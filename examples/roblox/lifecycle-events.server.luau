--!strict
-- Isolated Studio-only example: memory storage, no real player data or backend writes.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() or game.GameId ~= 0 or game.PlaceId ~= 0 then
    warn("Lifecycle event example requires an unpublished local Studio place")
    return
end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local P = require(script.Parent.DrayceDevelopment).Persistence
local records: {[string]: any} = {}
local adapter = {
    read = function(key: string): any return records[key] end,
    update = function(key: string, transform: (any) -> any): any
        local value = transform(records[key])
        if value ~= nil then records[key] = value end
        return value
    end,
}
local manager = P.Lifecycle.new({adapter = adapter, clock = os.time, elapsed = time,
    ttl = 90, safetyMargin = 15, saveInterval = 10, maxEntries = 32, maxInFlight = 4})
local playerKeys: {[Player]: string} = {}
local stopping = false
local function dispatch(work: () -> ())
    task.spawn(work)
end
local function onAdded(player: Player)
    if stopping or playerKeys[player] or player.Parent ~= Players then return end
    -- Synthetic ID, not an actual user ID; no real persistence in this example.
    local key = "demo-" .. HttpService:GenerateGUID(false)
    playerKeys[player] = key
    local opened = manager.Open(key, HttpService:GenerateGUID(false), 1, {Coins = 100})
    if opened == "ok" and playerKeys[player] == key and not stopping then
        local _, _, token = manager.Get(key)
        assert(manager.Replace(key, {Coins = 80}, token) == "ok")
        print("[PASS] Lifecycle PlayerAdded opened synthetic record")
    elseif opened ~= "closing" then
        warn("Lifecycle demo admission did not complete:", opened)
    end
end
local function onRemoving(player: Player)
    local key = playerKeys[player]
    playerKeys[player] = nil
    if not key then return end
    manager.RequestClose(key)
    print("Lifecycle PlayerRemoving requested close")
    manager.Pump(dispatch)
end
Players.PlayerAdded:Connect(onAdded)
Players.PlayerRemoving:Connect(onRemoving)
game:BindToClose(function()
    stopping = true
    manager.BeginShutdown(20)
    while true do
        local report = manager.ShutdownStatus()
        if report.complete or report.expired then
            print("Lifecycle BindToClose: pending=", #report.pending, "failed=", #report.failed)
            break
        end
        manager.Pump(dispatch)
        task.wait(0.1)
    end
end)
for _, player in Players:GetPlayers() do task.spawn(onAdded, player) end
task.spawn(function()
    local autosaved: {[string]: boolean} = {}
    while not stopping do
        manager.Pump(dispatch)
        for _, key in manager.Keys() do
            local status = manager.Status(key)
            if status.state == "active" and status.revision and status.revision >= 2 and not status.dirty and not autosaved[key] then
                autosaved[key] = true
                print("[PASS] Lifecycle event autosave confirmed")
            elseif status.state == "closed" then
                print("[PASS] Lifecycle event release confirmed")
                manager.Forget(key)
                autosaved[key] = nil
                records[key] = nil -- local mock memory only, not a DataStore deletion
            end
        end
        task.wait(0.25)
    end
end)
