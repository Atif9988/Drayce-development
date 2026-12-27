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

-- A slow acquisition may finish, but it must not start a save after the deadline.
do
    local now = 0
    local stored: any = nil
    local function runLate(): string
        Harness.Run({
            persistence = P, key = "late", owner = "owner-A", role = "A",
            clock = function() return 1000 end, elapsed = function() return now end,
            wait = function() error("unexpected wait") end, log = function() end,
            adapter = {
                read = function() return nil end,
                update = function(_: string, transform: (any) -> any)
                    stored = transform(stored)
                    now = 420
                    return stored
                end,
            },
        })
        return "unexpected success"
    end
    local ok, message = pcall(runLate)
    assert(not ok and string.find(tostring(message), "deadline"))
    assert(stored.revision == 1 and stored.data.Coins == 100, "Save started after deadline")
end

-- The active-lease check must not itself commit a takeover if a clock tick
-- falls between checking the lease and deciding the result of the same callback.
do
    local now, probing = 109, false
    local record: any = {format = "session-v1", revision = 2, schemaVersion = 1,
        data = {Coins = 80, stage = "A-saved", a = "owner-A"},
        lease = {owner = "owner-A", fence = 1, expiresAt = 110}}
    local worker = coroutine.create(function()
        Harness.Run({
            persistence = P, key = "boundary", owner = "owner-B", role = "B",
            clock = function()
                local sample = now
                if probing then now = 110 end
                return sample
            end,
            elapsed = function() return 0 end, wait = function() error("unexpected wait") end,
            log = function(line)
                if string.find(line, "B active lease busy", 1, true) then coroutine.yield("busy") end
            end,
            adapter = {
                read = function(key: string) return if key == "boundary" then record else nil end,
                update = function(_: string, transform: (any) -> any)
                    probing = true
                    local candidate = transform(record)
                    probing = false
                    if candidate then record = candidate end
                    return candidate
                end,
            },
        })
    end)
    local ok, result = coroutine.resume(worker)
    assert(record.revision == 2 and record.lease.owner == "owner-A", "Busy probe changed ownership")
    assert(ok and result == "busy")
    coroutine.close(worker)
end
print("All contention harness simulation tests passed!")
