--!strict
-- Drayce Development
-- Unit tests for the Retry module.

local Retry = require("../src/Utilities/Retry")

-- Test immediate success
local success, result, attempts = Retry.Run(function()
    return "Success"
end, 3)

assert(success == true)
assert(result == "Success")
assert(attempts == 1)

-- Test recovery after temporary failures
local counter = 0

success, result, attempts = Retry.Run(function()
    counter += 1

    if counter < 3 then
        error("Temporary failure")
    end

    return "Recovered"
end, 5)

assert(success == true)
assert(result == "Recovered")
assert(attempts == 3)

-- Test permanent failure
success, result, attempts = Retry.Run(function()
    error("Permanent failure")
end, 3)

assert(success == false)
assert(attempts == 3)
assert(string.find(tostring(result), "Permanent failure") ~= nil)

-- Test retry callback
local callbackCount = 0

Retry.Run(function()
    error("Test failure")
end, 4, function(attempt, lastError)
    callbackCount += 1

    assert(attempt == callbackCount)
    assert(lastError ~= nil)
end)

assert(callbackCount == 3)

-- Test invalid configurations
for _, invalid in ipairs({0, -1, 1.5, math.huge}) do
    assert(not pcall(function()
        Retry.Run(function() return nil end, invalid)
    end))
end

-- False and nil are successful return values, not thrown errors.
local okFalse, falseValue, falseAttempts = Retry.Run(function() return false end, 2)
assert(okFalse and falseValue == false and falseAttempts == 1)
local okNil, nilValue = Retry.Run(function() return nil end, 2)
assert(okNil and nilValue == nil)
local predicateCalls = 0
local retryCalls = 0
local stopped, _, stoppedAt = Retry.Run(function() error("permanent") end, 5,
    function() retryCalls += 1 end,
    {shouldRetry = function(attempt, _failure)
        predicateCalls += 1
        return attempt < 2
    end})
assert(not stopped and stoppedAt == 2 and predicateCalls == 2 and retryCalls == 1)
assert(not pcall(function()
    Retry.Run(function() error("failure") end, 2, function() error("hook failure") end)
end))
assert(not pcall(function()
    Retry.Run(function() error("failure") end, 2, nil, {shouldRetry = function() error("predicate failure") end})
end))
assert(not pcall(function() Retry.Run(function() return 1 end, 2^53) end))

print("All Retry tests passed!")
