--!strict
-- Copy into a Script beside the six ModuleScripts in Roblox Studio.
local folder = script.Parent
local TableUtils = require(folder.TableUtils)
local Signal = require(folder.Signal)
local RateLimiter = require(folder.RateLimiter)
local Retry = require(folder.Retry)
local DataValidator = require(folder.DataValidator)
local ResourceManager = require(folder.ResourceManager)

local original = {nested = {value = 10}}
local clone = TableUtils.DeepCopy(original)
clone.nested.value = 20
assert(original.nested.value == 10)
local signal = Signal.new()
local result = 0
local connection = signal:Connect(function(value) result = value end)
signal:Fire(7)
assert(result == 7)
connection:Disconnect()
signal:Fire(9)
assert(result == 7)
local now = 0
local limiter = RateLimiter.new(1, 1, function() return now end)
assert(limiter:Allow(123) and not limiter:Allow(123))
now = 1
assert(limiter:PruneIdle(1) == 1 and limiter:Allow(123))
local ok, value = Retry.Run(function() return 42 end, 2)
assert(ok and value == 42)
assert(DataValidator.Validate({position = Vector3.new()}, {position = {kind = "Vector3"}}, {rejectUnknown = true}))
local wallet = ResourceManager.new({Coins = 100})
assert(wallet:Spend({Coins = 20}) and wallet:Get("Coins") == 80)
print("Drayce Studio smoke passed")
