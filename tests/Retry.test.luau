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
assert(string.find(tostring(result), "Permanent failure"))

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
        Retry.Run(function() end, invalid)
    end))
end

print("All Retry tests passed!")
