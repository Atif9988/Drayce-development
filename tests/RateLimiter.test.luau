--!strict
-- Drayce Development
-- Unit tests for the RateLimiter module.

local RateLimiter = require("../src/Utilities/RateLimiter")

local currentTime = 0

local limiter = RateLimiter.new(3, 1, function()
    return currentTime
end)

-- Test initial capacity
assert(limiter:Allow("Player1") == true)
assert(limiter:Allow("Player1") == true)
assert(limiter:Allow("Player1") == true)

-- Test request blocking
assert(limiter:Allow("Player1") == false)

-- Test independent player limits
assert(limiter:Allow("Player2") == true)

-- Test token replenishment
currentTime += 1

assert(limiter:Allow("Player1") == true)
assert(limiter:Allow("Player1") == false)

-- Test maximum capacity
currentTime += 100

assert(limiter:Allow("Player1") == true)
assert(limiter:Allow("Player1") == true)
assert(limiter:Allow("Player1") == true)
assert(limiter:Allow("Player1") == false)

-- Test individual reset
limiter:Reset("Player1")
assert(limiter:Allow("Player1") == true)

-- Test complete cleanup
limiter:Clear()
assert(limiter:Allow("Player1") == true)
assert(limiter:Allow("Player2") == true)

-- Test invalid configurations
assert(not pcall(function()
    RateLimiter.new(0, 1)
end))

assert(not pcall(function()
    RateLimiter.new(3, 0)
end))

print("All RateLimiter tests passed!")
