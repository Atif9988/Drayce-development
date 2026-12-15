--!strict
-- Drayce Development
-- Token bucket rate limiter for Luau applications.

local RateLimiter = {}

type Bucket = {
    tokens: number,
    lastUpdate: number
}

function RateLimiter.new(
    capacity: number,
    refillRate: number,
    clock: (() -> number)?
)
    assert(
        capacity >= 1 and capacity < math.huge,
        "Capacity must be positive and finite"
    )

    assert(
        refillRate > 0 and refillRate < math.huge,
        "Refill rate must be positive and finite"
    )

    local getTime = clock or os.clock
    local buckets: {[string | number]: Bucket} = {}
    local limiter = {}

    function limiter:Allow(key: string | number): boolean
        local now = getTime()
        local bucket = buckets[key]

        if not bucket then
            bucket = {
                tokens = capacity,
                lastUpdate = now
            }

            buckets[key] = bucket
        end

        local elapsed = math.max(0, now - bucket.lastUpdate)

        bucket.tokens = math.min(
            capacity,
            bucket.tokens + elapsed * refillRate
        )

        bucket.lastUpdate = math.max(now, bucket.lastUpdate)

        if bucket.tokens < 1 then
            return false
        end

        bucket.tokens -= 1
        return true
    end

    function limiter:Reset(key: string | number)
        buckets[key] = nil
    end

    function limiter:Clear()
        table.clear(buckets)
    end

    return limiter
end

return RateLimiter
