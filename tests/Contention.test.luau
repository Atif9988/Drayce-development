--!strict
local P = require("../src/Utilities/Persistence")
local Harness = require("../examples/standalone/ContentionHarness")
-- Deterministic two-coroutine simulation of the exact test-only orchestration.
local function runScenario(failStale: boolean)
    local records: {[string]: any} = {}
    local now = 1000
    local log: {string} = {}
    local failCount = 0
    local adapter: P.Adapter = {
        read = function(key) return records[key] end,
        update = function(key, transform)
            if failStale and key == "cont-fresh" and records[key] and records[key].revision == 4 then
                failCount += 1
                error("simulated transport failure")
            end
            local value = transform(records[key])
            if value ~= nil then records[key] = value end
            return value
        end,
    }
    local function worker(role: string): thread
        return coroutine.create(function()
            Harness.Run({
                persistence = P, adapter = adapter, key = "cont-fresh", owner = "owner-" .. role, role = role,
                clock = function() return now end, elapsed = function() return now - 1000 end,
                wait = function(seconds) coroutine.yield(seconds) end,
                log = function(message) table.insert(log, message) end,
            })
        end)
    end
    local threads = {worker("B"), worker("A")}
    local due = {1000, 1000}
    local errors = 0
    for _ = 1, 430 do
        for i, co in threads do
            if coroutine.status(co) ~= "dead" and now >= due[i] then
                local ok, waitFor = coroutine.resume(co)
                if not ok then
                    errors += 1
                elseif coroutine.status(co) ~= "dead" then
                    assert(type(waitFor) == "number")
                    due[i] = now + waitFor
                end
            end
        end
        if coroutine.status(threads[1]) == "dead" and coroutine.status(threads[2]) == "dead" then break end
        now += 1
    end
    assert(coroutine.status(threads[1]) == "dead" and coroutine.status(threads[2]) == "dead")
    local output = table.concat(log, "\n")
    if failStale then
        assert(errors == 2 and failCount == 1)
        assert(records["cont-fresh"].revision == 4 and records["cont-fresh"].data.Coins == 60)
        assert(records["cont-fresh-ack"] == nil)
        assert(not string.find(output, "contention role A passed", 1, true))
        assert(not string.find(output, "contention role B passed", 1, true))
    else
        assert(errors == 0)
        assert(records["cont-fresh"].revision == 5 and records["cont-fresh"].lease == nil)
        assert(records["cont-fresh"].data.Coins == 70)
        assert(string.find(output, "B active lease busy", 1, true) ~= nil)
        assert(string.find(output, "A stale write rejected", 1, true) ~= nil)
        assert(string.find(output, "contention role A passed", 1, true) ~= nil)
        assert(string.find(output, "contention role B passed", 1, true) ~= nil)
    end
end
runScenario(false)
runScenario(true)
print("All contention harness simulation tests passed!")
