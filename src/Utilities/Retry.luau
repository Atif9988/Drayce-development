--!strict
-- Drayce Development
-- Reusable retry utility for Luau applications.

local Retry = {}

function Retry.Run(
    operation: () -> any,
    maxAttempts: number,
    onRetry: ((number, any) -> ())?
): (boolean, any, number)

    assert(
        type(operation) == "function",
        "Operation must be a function"
    )

    assert(
        maxAttempts >= 1
        and maxAttempts < math.huge
        and maxAttempts % 1 == 0,
        "Maximum attempts must be a positive integer"
    )

    local lastError: any = nil

    for attempt = 1, maxAttempts do
        local success, result = pcall(operation)

        if success then
            return true, result, attempt
        end

        lastError = result

        if attempt < maxAttempts and onRetry then
            onRetry(attempt, lastError)
        end
    end

    return false, lastError, maxAttempts
end

return Retry
