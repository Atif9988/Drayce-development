--!strict
-- Standalone Luau can force collection, so the reachability check needs no sleeps.
local P = require("../src/Utilities/Persistence")
local collect: (string) -> () = rawget(_G, "collectgarbage") :: any

local function runDispatch(reject: boolean)
    local stored: any = nil
    local now = 100
    local adapter: P.Adapter = {
        read = function() return stored end,
        update = function(_, transform)
            local value = transform(stored)
            if value then stored = value end
            return value
        end,
    }
    local manager = P.Lifecycle.new({adapter = adapter, clock = function() return now end,
        elapsed = function() return now - 100 end, ttl = 30, safetyMargin = 5,
        saveInterval = 10, maxEntries = 1, maxInFlight = 1})
    assert(manager.Open("p", "owner", 1, {Coins = 100}) == "ok")
    now = 110
    local callbacks: {() -> ()} = {}
    local count = manager.Pump(function(work)
        table.insert(callbacks, work)
        if reject then error("dispatcher rejected work") end
    end)
    assert(count == (if reject then 0 else 1))
    local job = assert(callbacks[1])
    job()
    job()
    assert(manager.Status("p").revision == (if reject then 1 else 2))
    local weak: {[string]: any} = {manager = manager, adapter = adapter}
    return setmetatable(weak, {__mode = "v"}), job
end

for _, reject in {false, true} do
    local weak, retainedJob = runDispatch(reject)
    collect("collect")
    assert(next(weak) == nil, "Finished or rejected work kept the coordinator alive")
    retainedJob() -- the host may retain a callback, but it must be inert
end
print("All lifecycle callback cleanup tests passed!")
