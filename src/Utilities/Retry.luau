--!strict
-- Bounded retry utility with optional retry predicate.
local Retry = {}

export type Options = {shouldRetry: ((number, any) -> boolean)?}

function Retry.Run(
    operation: () -> any,
    maxAttempts: number,
    onRetry: ((number, any) -> ())?,
    options: Options?
): (boolean, any, number)
    assert(type(operation) == "function", "Operation must be a function")
    assert(type(maxAttempts) == "number" and maxAttempts >= 1
        and maxAttempts <= 9007199254740991 and maxAttempts % 1 == 0,
        "Maximum attempts must be a positive safe integer")
    assert(onRetry == nil or type(onRetry) == "function", "Retry callback must be a function")
    assert(options == nil or type(options) == "table", "Options must be a table")
    local shouldRetry = if options then options.shouldRetry else nil
    assert(shouldRetry == nil or type(shouldRetry) == "function", "Retry predicate must be a function")

    local lastError: any = nil
    for attempt = 1, maxAttempts do
        local success, result = pcall(operation)
        if success then
            return true, result, attempt
        end
        lastError = result
        if attempt < maxAttempts then
            if shouldRetry and not shouldRetry(attempt, lastError) then
                return false, lastError, attempt
            end
            if onRetry then
                onRetry(attempt, lastError)
            end
        end
    end
    return false, lastError, maxAttempts
end

return Retry
