--!strict
local RateLimiter = require("../../src/Utilities/RateLimiter")
local ResourceManager = require("../../src/Utilities/ResourceManager")
local DataValidator = require("../../src/Utilities/DataValidator")
local Signal = require("../../src/Utilities/Signal")
local TableUtils = require("../../src/Utilities/TableUtils")
local Retry = require("../../src/Utilities/Retry")

local schema: DataValidator.Schema = {
    quantity = {kind = "number", required = true, integer = true, min = 1, max = 5},
}
local wallet = ResourceManager.new({Coins = 100})
local changed = Signal.new()
local notices = 0
local connection = changed:Connect(function() notices += 1 end)
local clock = 0
local limiter = RateLimiter.new(2, 1, function() return clock end)
local function purchase(key: number, request: any): boolean
    if not limiter:Allow(key) then return false end
    if not DataValidator.Validate(request, schema, {rejectUnknown = true}) then return false end
    if not wallet:Spend({Coins = 10 * request.quantity}) then return false end
    changed:Fire(wallet:Get("Coins"))
    return true
end
assert(purchase(1, {quantity = 2}))
assert(not purchase(1, {quantity = -1}))
assert(not purchase(1, {quantity = 1}))
clock = 1
assert(purchase(1, {quantity = 1}))
assert(wallet:Get("Coins") == 70 and notices == 2)
local snapshot = TableUtils.DeepCopy(wallet:GetAll())
snapshot.Coins = 0
assert(wallet:Get("Coins") == 70)
local ok, balance = Retry.Run(function() return wallet:Get("Coins") end, 2)
assert(ok and balance == 70)
connection:Disconnect()
print("Standalone purchase example passed")
