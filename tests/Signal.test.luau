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

print("All Signal tests passed!")
