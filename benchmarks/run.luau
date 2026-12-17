--!strict
-- Informational benchmark; no timing threshold is used for CI correctness.
local TableUtils = require("../src/Utilities/TableUtils")
local Signal = require("../src/Utilities/Signal")
local RateLimiter = require("../src/Utilities/RateLimiter")
local Retry = require("../src/Utilities/Retry")
local DataValidator = require("../src/Utilities/DataValidator")
local ResourceManager = require("../src/Utilities/ResourceManager")

local iterations = 10000
local trials = 5
type Work = () -> ()
local function measure(name: string, work: Work)
    work() -- warm-up
    local times: {number} = {}
    local heapChanges: {number} = {}
    for _ = 1, trials do
        local heapBefore = gcinfo()
        local start = os.clock()
        work()
        table.insert(times, (os.clock() - start) * 1000)
        table.insert(heapChanges, gcinfo() - heapBefore)
    end
    table.sort(times)
    table.sort(heapChanges)
    print(string.format("%s | %d | %.3f | %.1f", name, iterations, times[3], heapChanges[3]))
end

print("case | iterations | median ms | median net Lua heap delta KiB")
local graph = {a = {x = 1}, b = {x = 2}}
measure("TableUtils.DeepCopy", function()
    for _ = 1, iterations do
        local copy = TableUtils.DeepCopy(graph)
        assert(copy.a.x == 1 and copy.a ~= graph.a)
    end
end)
local signal = Signal.new()
local count = 0
for _ = 1, 10 do signal:Connect(function() count += 1 end) end
measure("Signal.Fire (10 listeners)", function()
    count = 0
    for _ = 1, iterations do signal:Fire() end
    assert(count == iterations * 10)
end)
measure("RateLimiter.Allow", function()
    local limiter = RateLimiter.new(iterations, 1, function() return 0 end)
    for _ = 1, iterations do assert(limiter:Allow(1)) end
    assert(not limiter:Allow(1))
end)
measure("Retry.Run (success)", function()
    local function operation() return 42 end
    for _ = 1, iterations do
        local ok, result = Retry.Run(operation, 2)
        assert(ok and result == 42)
    end
end)
local schema: DataValidator.Schema = {amount = {kind = "number", integer = true, min = 0, required = true}}
measure("DataValidator.Validate", function()
    local data = {amount = 42}
    for _ = 1, iterations do assert((DataValidator.Validate(data, schema, {rejectUnknown = true}))) end
end)
measure("ResourceManager.Spend", function()
    local wallet = ResourceManager.new({Coins = iterations})
    local cost = {Coins = 1}
    for _ = 1, iterations do assert(wallet:Spend(cost)) end
    assert(wallet:Get("Coins") == 0)
end)
