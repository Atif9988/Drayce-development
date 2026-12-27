--!strict
-- Drayce Development
-- Unit tests for the ResourceManager module.

local ResourceManager = require("../src/Utilities/ResourceManager")

local manager = ResourceManager.new({
    Coins = 1000,
    Gems = 50,
    Wood = 200
})

-- Test initial balances
assert(manager:Get("Coins") == 1000)
assert(manager:Get("Gems") == 50)
assert(manager:Get("Wood") == 200)

-- Test unknown resources
assert(manager:Get("Stone") == 0)

-- Test resource addition
assert(manager:Add("Coins", 500) == 1500)
assert(manager:Add("Stone", 100) == 100)

-- Test affordability
assert(manager:CanAfford({
    Coins = 500,
    Wood = 100
}))

assert(not manager:CanAfford({
    Gems = 100
}))

-- Test successful spending
assert(manager:Spend({
    Coins = 500,
    Wood = 100
}))

assert(manager:Get("Coins") == 1000)
assert(manager:Get("Wood") == 100)

-- Test failed spending without partial deductions
assert(not manager:Spend({
    Coins = 500,
    Gems = 100
}))

assert(manager:Get("Coins") == 1000)
assert(manager:Get("Gems") == 50)

-- Test invalid amounts
for _, amount in ipairs({-1, 1.5, math.huge, 0 / 0}) do
    assert(not pcall(function()
        manager:Add("Coins", amount)
    end))
end

assert(not manager:Spend({Coins = -100}))

-- Test snapshot isolation
local snapshot = manager:GetAll()
snapshot.Coins = 999999

assert(manager:Get("Coins") == 1000)

-- Test empty initialization
local empty = ResourceManager.new()
assert(empty:Get("Coins") == 0)

-- Test invalid initial resources
assert(not pcall(function()
    ResourceManager.new({Coins = -100})
end))

-- Safe integer boundaries and atomic failure on overflow.
local maxSafe = 9007199254740991
local boundary = ResourceManager.new({Coins = maxSafe - 1, Gems = 10})
assert(boundary:Add("Coins", 1) == maxSafe)
assert(not pcall(function()
    boundary:Add("Coins", 1)
end))
assert(boundary:Get("Coins") == maxSafe)
assert(not pcall(function()
    boundary:Add("Gems", maxSafe + 1)
end))
assert(boundary:Get("Gems") == 10)
assert(not pcall(function()
    ResourceManager.new({Coins = maxSafe + 1})
end))
assert(not boundary:CanAfford({Coins = maxSafe + 1}))
assert(not boundary:Spend({Gems = 1, Coins = maxSafe + 1}))
assert(boundary:Get("Coins") == maxSafe)
assert(boundary:Get("Gems") == 10)
assert(boundary:Spend({Coins = 1}))
assert(boundary:Get("Coins") == maxSafe - 1)
assert(boundary:Spend({Coins = maxSafe - 1}))
assert(boundary:Get("Coins") == 0)

-- A zero cost is affordable, but spending it must not create unknown resources.
local wallet = ResourceManager.new({Coins = 5, Known = 0})
assert(wallet:Spend({Unknown = 0, Known = 0}))
assert(wallet:GetAll().Unknown == nil and wallet:GetAll().Known == 0)

-- Dynamic callers cannot inject non-string names or charge a partial malformed cost.
for _, key in {1, false, {}} :: {any} do
    local badCost: any = {Coins = 1, [key] = 0}
    assert(not wallet:CanAfford(badCost))
    assert(not wallet:Spend(badCost))
    assert(wallet:Get("Coins") == 5)
    assert(not pcall(function() wallet:Add(key, 1) end))
    assert(not pcall(function() ResourceManager.new(badCost) end))
    assert(wallet:GetAll()[key] == nil)
end
assert(not wallet:CanAfford(nil :: any))
assert(not wallet:Spend(false :: any))
assert(not pcall(function() ResourceManager.new(false :: any) end))
print("All ResourceManager tests passed!")
