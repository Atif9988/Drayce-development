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

-- Clock rollback cannot refill twice; pruning must not reset debt.
local t = 0
local limited = RateLimiter.new(2, 0.5, function() return t end)
assert(limited:Allow("a") and limited:Allow("a"))
t = 2
assert(limited:Allow("a"))
t = 1
assert(not limited:Allow("a"))
assert(limited:PruneIdle(0) == 0)
t = 3
assert(not limited:Allow("a"))
t = 7
assert(limited:PruneIdle(5) == 0)
t = 8
assert(limited:PruneIdle(5) == 1)
assert(limited:Allow("a") and limited:Allow("a"))
assert(not limited:Allow("a"))
assert(limited:Allow(1) and limited:Allow("1"))
assert(not pcall(function() limited:Allow(0 / 0) end))
assert(not pcall(function() limited:Allow(math.huge) end))
assert(not pcall(function() limited:Allow({} :: any) end))
assert(not pcall(function() limited:PruneIdle(-1) end))
for _, invalid in ipairs({math.huge, -math.huge, 0 / 0}) do
    t = invalid
    assert(not pcall(function() limited:Allow("a") end))
    assert(not pcall(function() limited:PruneIdle(0) end))
end
t = 8
assert(not limited:Allow("a"))
assert(not pcall(function() RateLimiter.new(2^53, 1) end))

-- Even after reclamation, a rolled-back clock cannot grant extra tokens.
local tick = 0
local monotonic = RateLimiter.new(1, 1, function() return tick end)
assert(monotonic:Allow("player"))
tick = 10
assert(monotonic:PruneIdle(1) == 1)
tick = 2
assert(monotonic:Allow("player"))
tick = 10
assert(not monotonic:Allow("player"))
tick = 11
assert(monotonic:Allow("player"))

print("All RateLimiter tests passed!")
