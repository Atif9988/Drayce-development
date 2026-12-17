--!strict
-- Drayce Development
-- Unit tests for the Signal module.

local Signal = require("../src/Utilities/Signal")

local signal = Signal.new()

-- Test event dispatch
local received = 0

local connection = signal:Connect(function(value)
    received = value
end)

signal:Fire(100)
assert(received == 100, "Event dispatch failed")

-- Test disconnection
connection:Disconnect()
signal:Fire(200)
assert(received == 100, "Disconnection failed")

-- Test multiple listeners
local count = 0

signal:Connect(function()
    count += 1
end)

signal:Connect(function()
    count += 1
end)

signal:Fire()
assert(count == 2, "Multiple listeners failed")

-- Test connection cleanup
signal:DisconnectAll()
signal:Fire()
assert(count == 2, "Connection cleanup failed")

-- Test multiple arguments
local result = 0

signal:Connect(function(a, b)
    result = a + b
end)

signal:Fire(10, 20)
assert(result == 30, "Multiple arguments failed")

-- Test repeated disconnection
local temporary = signal:Connect(function() end)

temporary:Disconnect()
temporary:Disconnect()

signal:DisconnectAll()

-- Snapshot ordering: new listeners wait until the next dispatch, removed ones skip.
local mutation = Signal.new()
local order: {string} = {}
local later: any
mutation:Connect(function()
    table.insert(order, "first")
    later:Disconnect()
    mutation:Connect(function() table.insert(order, "new") end)
end)
later = mutation:Connect(function() table.insert(order, "removed") end)
mutation:Fire()
assert(table.concat(order, ",") == "first")
mutation:Fire()
assert(table.concat(order, ",") == "first,first,new")

local failFast = Signal.new()
local reached = false
local broken = failFast:Connect(function() error("listener failure") end)
failFast:Connect(function() reached = true end)
assert(not pcall(function() failFast:Fire() end))
assert(not reached)
broken:Disconnect()
failFast:Fire()
assert(reached)

local reentrant = Signal.new()
local seen: {number} = {}
reentrant:Connect(function(value)
    table.insert(seen, value)
    if value == 1 then reentrant:Fire(2) end
end)
reentrant:Fire(1)
assert(seen[1] == 1 and seen[2] == 2 and #seen == 2)
local clearing = Signal.new()
clearing:Connect(function() clearing:DisconnectAll() end)
local skipped = clearing:Connect(function() error("should not run") end)
clearing:Fire()
skipped:Disconnect()

print("All Signal tests passed!")
