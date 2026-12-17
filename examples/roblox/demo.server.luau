--!strict
-- Run the demo place on a server, not in a production experience.
local Toolkit = require(script.Parent.DrayceDevelopment)
local wallet = Toolkit.ResourceManager.new({Coins = 100})
local clock = 0
local limiter = Toolkit.RateLimiter.new(2, 1, function() return clock end)
local changed = Toolkit.Signal.new()
local notifications = 0
local connection = changed:Connect(function(balance)
    notifications += 1
    print("Balance:", balance)
end)
local schema = {quantity = {kind = "number", required = true, integer = true, min = 1, max = 5}}
-- Prices and the key belong to the server. This is a local simulation, not a RemoteEvent handler.
local function purchase(key: number, request: any): boolean
    if not limiter:Allow(key) then return false end
    if not Toolkit.DataValidator.Validate(request, schema, {rejectUnknown = true}) then return false end
    if not wallet:Spend({Coins = request.quantity * 10}) then return false end
    changed:Fire(wallet:Get("Coins"))
    return true
end
assert(purchase(1, {quantity = 2}))
assert(not purchase(1, {quantity = -1}))
assert(not purchase(1, {quantity = 1}))
clock = 1
assert(purchase(1, {quantity = 1}))
assert(wallet:Get("Coins") == 70 and notifications == 2)
local snapshot = Toolkit.TableUtils.DeepCopy(wallet:GetAll())
snapshot.Coins = 0
assert(wallet:Get("Coins") == 70)
local ok, result = Toolkit.Retry.Run(function() return wallet:Get("Coins") end, 2)
assert(ok and result == 70)
connection:Disconnect()
print("Drayce package demo passed")
