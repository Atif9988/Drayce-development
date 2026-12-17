--!strict
-- Token bucket limiter with explicit safe idle-bucket reclamation.
local RateLimiter = {}
type Key = string | number
type Bucket = {tokens: number, lastUpdate: number}

local function finite(value: any): boolean
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function validKey(key: any): boolean
    return type(key) == "string" or finite(key)
end

function RateLimiter.new(capacity: number, refillRate: number, clock: (() -> number)?)
    assert(finite(capacity) and capacity >= 1 and capacity <= 9007199254740991,
        "Capacity must be finite and between 1 and 2^53 - 1")
    assert(finite(refillRate) and refillRate > 0, "Refill rate must be positive and finite")
    assert(clock == nil or type(clock) == "function", "Clock must be a function")
    local getTime = clock or os.clock
    local buckets: {[Key]: Bucket} = {}
    local limiter = {}
    local lastObserved: number? = nil

    local function now(): number
        local value = getTime()
        assert(finite(value), "Clock must return a finite number")
        local previous = lastObserved
        local monotonic = if previous == nil then value else math.max(previous, value)
        lastObserved = monotonic
        return monotonic
    end

    local function available(bucket: Bucket, time: number): number
        return math.min(capacity, bucket.tokens + math.max(0, time - bucket.lastUpdate) * refillRate)
    end

    function limiter:Allow(key: Key): boolean
        assert(validKey(key), "Expected a string or finite numeric key")
        local time = now()
        local bucket = buckets[key]
        if not bucket then
            bucket = {tokens = capacity, lastUpdate = time}
            buckets[key] = bucket
        end
        bucket.tokens = available(bucket, time)
        bucket.lastUpdate = math.max(time, bucket.lastUpdate)
        if bucket.tokens < 1 then
            return false
        end
        bucket.tokens -= 1
        return true
    end

    -- Reclaim only idle buckets that have completely refilled.
    -- Removing a partially depleted bucket would grant extra requests.
    function limiter:PruneIdle(minIdleSeconds: number): number
        assert(finite(minIdleSeconds) and minIdleSeconds >= 0, "Idle threshold must be nonnegative and finite")
        local time = now()
        local removed = 0
        for key, bucket in pairs(buckets) do
            if time >= bucket.lastUpdate and time - bucket.lastUpdate >= minIdleSeconds
                and available(bucket, time) >= capacity then
                buckets[key] = nil
                removed += 1
            end
        end
        return removed
    end

    function limiter:Reset(key: Key)
        assert(validKey(key), "Expected a string or finite numeric key")
        buckets[key] = nil
    end

    function limiter:Clear()
        table.clear(buckets)
    end

    return limiter
end

return RateLimiter
