--!strict
-- Optimistic single-key persistence. No background work or implicit write retries.
local Persistence = {}
local MAX_INT = 9007199254740991
local MAX_DEPTH = 32
local MAX_NODES = 20000
local MAX_TEXT = 200000

export type Record = {revision: number, schemaVersion: number, data: {[any]: any}}
export type Result = {status: string, record: Record?, detail: string?}
export type Adapter = {
    read: (string) -> any,
    update: (string, (any) -> any) -> any,
}
export type Migration = ({[any]: any}) -> {[any]: any}

local function integer(n: any, minimum: number): boolean
    return type(n) == "number" and n >= minimum and n <= MAX_INT and n % 1 == 0
end

local function validKey(key: any): boolean
    return type(key) == "string" and #key > 0 and #key <= 50 and utf8.len(key) ~= nil
end

-- A deliberately conservative subset of DataStore-compatible values.
-- Reject shared table identity, cycles, metatables, sparse and mixed-key tables.
local function copyData(input: any): (boolean, any)
    local seen: {[any]: boolean} = {}
    local nodes = 0
    local bytes = 0
    local function visit(value: any, depth: number): any
        nodes += 1
        assert(nodes <= MAX_NODES and depth <= MAX_DEPTH, "Data exceeds structural budget")
        local kind = type(value)
        if kind == "string" then
            bytes += #value
            assert(bytes <= MAX_TEXT and utf8.len(value) ~= nil, "Invalid or excessive text")
            return value
        elseif kind == "number" then
            assert(value == value and math.abs(value) < math.huge, "Non-finite number")
            return value
        elseif kind == "boolean" then
            return value
        end
        assert(kind == "table" and getmetatable(value) == nil, "Unsupported data value")
        assert(not seen[value], "Shared or cyclic table")
        seen[value] = true
        local out: {[any]: any} = {}
        local count, maxIndex = 0, 0
        local mode = ""
        for key, child in next, value do
            count += 1
            if type(key) == "string" then
                assert(mode ~= "array", "Mixed keys")
                mode = "map"
                bytes += #key
                assert(bytes <= MAX_TEXT and utf8.len(key) ~= nil, "Invalid or excessive key text")
            else
                assert(integer(key, 1) and mode ~= "map", "Invalid array key")
                mode = "array"
                maxIndex = math.max(maxIndex, key)
            end
            out[key] = visit(child, depth + 1)
        end
        assert(mode ~= "array" or maxIndex == count, "Sparse array")
        return out
    end
    if type(input) ~= "table" then return false, "Root data must be a table" end
    return pcall(visit, input, 1)
end

local function decode(raw: any): Record?
    if type(raw) ~= "table" or getmetatable(raw) ~= nil then return nil end
    for key in next, raw do
        if key ~= "revision" and key ~= "schemaVersion" and key ~= "data" then return nil end
    end
    if not integer(raw.revision, 1) or not integer(raw.schemaVersion, 1) then return nil end
    local ok, data = copyData(raw.data)
    if not ok then return nil end
    return {revision = raw.revision, schemaVersion = raw.schemaVersion, data = data}
end

local function result(status: string, record: Record?, detail: string?): Result
    return {status = status, record = record, detail = detail}
end

local function checkAdapter(adapter: Adapter)
    assert(type(adapter) == "table" and type(adapter.read) == "function" and type(adapter.update) == "function", "Invalid adapter")
end

-- read must bypass any cache when used to reconcile an uncertain write.
function Persistence.Read(adapter: Adapter, key: string): Result
    checkAdapter(adapter)
    if not validKey(key) then return result("invalid", nil, "Invalid key") end
    local ok, raw = pcall(adapter.read, key)
    if not ok then return result("read_failed", nil, nil) end
    if raw == nil then return result("missing", nil, nil) end
    local record = decode(raw)
    if not record then return result("corrupt", nil, nil) end
    return result("ok", record, nil)
end

local function write(adapter: Adapter, key: string, expected: number, fromSchema: number, toSchema: number, data: any): Result
    checkAdapter(adapter)
    if not validKey(key) or not integer(expected, 0) or expected >= MAX_INT
        or not integer(fromSchema, 1) or not integer(toSchema, 1) or toSchema < fromSchema then
        return result("invalid", nil, "Invalid key, revision or schema")
    end
    local valid, snapshot = copyData(data)
    if not valid then return result("invalid", nil, "Invalid data") end
    local decision = "unknown"
    local function transform(raw: any): any
        -- Re-evaluate on every callback invocation. No external side effects.
        if raw == nil then
            if expected ~= 0 then decision = "conflict"; return nil end
        else
            local old = decode(raw)
            if not old then decision = "corrupt"; return nil end
            if old.revision ~= expected or old.schemaVersion ~= fromSchema then
                decision = "conflict"; return nil
            end
        end
        decision = "write"
        -- Fresh copy so a callback rerun cannot reuse a mutated output.
        local _, fresh = copyData(snapshot)
        return {revision = expected + 1, schemaVersion = toSchema, data = fresh}
    end
    local ok, raw = pcall(adapter.update, key, transform)
    -- A transport failure may have committed. Never report failure as rollback.
    if not ok then return result("unknown", nil, "Write outcome uncertain; reconcile with uncached read") end
    if raw == nil and (decision == "conflict" or decision == "corrupt") then
        return result(decision, nil, nil)
    end
    local saved = decode(raw)
    if decision ~= "write" or not saved or saved.revision ~= expected + 1 or saved.schemaVersion ~= toSchema then
        return result("unknown", nil, "Unexpected adapter response")
    end
    return result("ok", saved, nil)
end

function Persistence.Create(adapter: Adapter, key: string, schemaVersion: number, data: {[any]: any}): Result
    return write(adapter, key, 0, schemaVersion, schemaVersion, data)
end

function Persistence.Save(adapter: Adapter, key: string, expectedRevision: number, schemaVersion: number, data: {[any]: any}): Result
    if not integer(expectedRevision, 1) then return result("invalid", nil, "Save requires an existing revision") end
    return write(adapter, key, expectedRevision, schemaVersion, schemaVersion, data)
end

-- Migration functions run on detached data before the conditional write, never inside UpdateAsync.
-- Caller must supply pure, non-yielding steps and treat conflicts as requiring a fresh read.
function Persistence.Migrate(adapter: Adapter, key: string, record: Record, target: number, migrations: {[number]: Migration}): Result
    local old = decode(record)
    if not old or not integer(target, 1) or target <= old.schemaVersion or target - old.schemaVersion > 32
        or type(migrations) ~= "table" then return result("invalid", nil, "Invalid migration range") end
    local data = old.data
    for version = old.schemaVersion, target - 1 do
        local step = rawget(migrations, version)
        if type(step) ~= "function" then return result("invalid", nil, "Missing migration step") end
        local ok, migrated = pcall(step, data)
        if not ok then return result("invalid", nil, "Migration threw") end
        local valid, detached = copyData(migrated)
        if not valid then return result("invalid", nil, "Invalid migrated data") end
        data = detached
    end
    return write(adapter, key, old.revision, old.schemaVersion, target, data)
end

-- Separate on-disk format: never mix these keys with the v0.4 plain-record API.
export type Lease = {owner: string, fence: number, expiresAt: number}
export type SessionRecord = {format: string, revision: number, schemaVersion: number, data: {[any]: any}, lease: Lease?}
export type SessionResult = {status: string, record: SessionRecord?}
export type Handle = {read key: string, read owner: string, read fence: number, read revision: number, read schemaVersion: number}
export type Clock = () -> number
local Session = {}

local function ownerValid(owner: any): boolean
    return type(owner) == "string" and #owner >= 1 and #owner <= 128 and utf8.len(owner) ~= nil
end

local function decodeSession(raw: any): SessionRecord?
    if type(raw) ~= "table" or getmetatable(raw) ~= nil or raw.format ~= "session-v1" then return nil end
    for key in next, raw do
        if key ~= "format" and key ~= "revision" and key ~= "schemaVersion" and key ~= "data" and key ~= "lease" then return nil end
    end
    local old = decode({revision = raw.revision, schemaVersion = raw.schemaVersion, data = raw.data})
    if not old then return nil end
    local lease: Lease? = nil
    if raw.lease ~= nil then
        local l = raw.lease
        if type(l) ~= "table" or getmetatable(l) ~= nil then return nil end
        for k in next, l do
            if k ~= "owner" and k ~= "fence" and k ~= "expiresAt" then return nil end
        end
        if not ownerValid(l.owner) or not integer(l.fence, 1) or l.fence > old.revision
            or not integer(l.expiresAt, 1) then return nil end
        lease = {owner = l.owner, fence = l.fence, expiresAt = l.expiresAt}
    end
    return {format = "session-v1", revision = old.revision, schemaVersion = old.schemaVersion, data = old.data, lease = lease}
end

local function sessionResult(status: string, record: SessionRecord?): SessionResult
    return {status = status, record = record}
end

local function sameData(a: any, b: any): boolean
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in next, a do if not sameData(v, b[k]) then return false end end
    for k in next, b do if a[k] == nil then return false end end
    return true
end

local function equalRecord(a: SessionRecord, b: SessionRecord): boolean
    return a.revision == b.revision and a.schemaVersion == b.schemaVersion
        and sameData(a.lease, b.lease) and sameData(a.data, b.data)
end

-- Only trusted adapters that fulfill the atomic callback contract are supported.
local function sessionUpdate(adapter: Adapter, key: string, change: (any) -> (string, SessionRecord?)): SessionResult
    local decision = "unknown"
    local proposed: SessionRecord? = nil
    local function transform(raw: any): any
        local status, candidate = change(raw)
        decision, proposed = status, candidate
        -- Preserve a detached expected response even if the adapter mutates its output.
        return if candidate then decodeSession(candidate) else nil
    end
    local ok, raw = pcall(adapter.update, key, transform)
    if not ok then return sessionResult("unknown", nil) end
    if raw == nil and proposed == nil and decision ~= "ok" then return sessionResult(decision, nil) end
    local saved = decodeSession(raw)
    if decision ~= "ok" or not proposed or not saved or not equalRecord(proposed, saved) then
        return sessionResult("unknown", nil)
    end
    return sessionResult("ok", saved)
end

local function nowSeconds(clock: Clock): number
    local now = clock()
    assert(integer(now, 0) and now <= MAX_INT - 3600, "Invalid Unix clock")
    return now
end

local function ttlValid(ttl: any): boolean
    return integer(ttl, 1) and ttl <= 3600
end

function Session.Inspect(adapter: Adapter, key: string): SessionResult
    checkAdapter(adapter)
    if not validKey(key) then return sessionResult("invalid", nil) end
    local ok, raw = pcall(adapter.read, key)
    if not ok then return sessionResult("read_failed", nil) end
    if raw == nil then return sessionResult("missing", nil) end
    local record = decodeSession(raw)
    return if record then sessionResult("ok", record) else sessionResult("corrupt", nil)
end

-- Caller generates a fresh unique owner ID for every acquisition attempt.
function Session.Acquire(adapter: Adapter, key: string, owner: string, clock: Clock, ttl: number, schemaVersion: number, defaults: {[any]: any}): SessionResult
    checkAdapter(adapter)
    if not validKey(key) or not ownerValid(owner) or type(clock) ~= "function" or not ttlValid(ttl)
        or not integer(schemaVersion, 1) then return sessionResult("invalid", nil) end
    local valid, snapshot = copyData(defaults)
    if not valid then return sessionResult("invalid", nil) end
    return sessionUpdate(adapter, key, function(raw)
        local now = nowSeconds(clock)
        local old: SessionRecord? = nil
        if raw ~= nil then
            old = decodeSession(raw)
            if not old then return "corrupt", nil end
            if old.schemaVersion ~= schemaVersion then return "schema_conflict", nil end
            if old.lease and old.lease.expiresAt > now then return "busy", nil end
            if old.revision >= MAX_INT then return "exhausted", nil end
        end
        local revision = if old then old.revision + 1 else 1
        local _, data = copyData(if old then old.data else snapshot)
        return "ok", {format = "session-v1", revision = revision, schemaVersion = schemaVersion, data = data,
            lease = {owner = owner, fence = revision, expiresAt = now + ttl}}
    end)
end

-- Create a handle only from the caller's confirmed successful Acquire/Save/Renew result.
-- This is not an authentication boundary. Never construct ownership from Inspect alone.
function Session.Handle(key: string, record: SessionRecord): Handle?
    local decoded = decodeSession(record)
    if not validKey(key) or not decoded or not decoded.lease then return nil end
    return table.freeze({key = key, owner = decoded.lease.owner, fence = decoded.lease.fence,
        revision = decoded.revision, schemaVersion = decoded.schemaVersion})
end

local function mutateSession(adapter: Adapter, handle: Handle, clock: Clock, ttl: number, mode: string, data: any): SessionResult
    checkAdapter(adapter)
    if type(handle) ~= "table" or getmetatable(handle) ~= nil or not validKey(handle.key)
        or not ownerValid(handle.owner) or not integer(handle.fence, 1) or not integer(handle.revision, 1)
        or handle.fence > handle.revision or not integer(handle.schemaVersion, 1) or type(clock) ~= "function"
        or (mode ~= "release" and not ttlValid(ttl)) then return sessionResult("invalid", nil) end
    -- Capture immutable primitives before the backend can yield.
    local key, owner, fence, revision, schema = handle.key, handle.owner, handle.fence, handle.revision, handle.schemaVersion
    local snapshot: any = nil
    if mode ~= "renew" then
        local valid, detached = copyData(data)
        if not valid then return sessionResult("invalid", nil) end
        snapshot = detached
    end
    return sessionUpdate(adapter, key, function(raw)
        local now = nowSeconds(clock)
        if raw == nil then return "lost", nil end
        local old = decodeSession(raw)
        if not old then return "corrupt", nil end
        local lease = old.lease
        if not lease or lease.owner ~= owner or lease.fence ~= fence or lease.expiresAt <= now then return "lost", nil end
        if old.revision ~= revision or old.schemaVersion ~= schema then return "conflict", nil end
        if old.revision >= MAX_INT then return "exhausted", nil end
        local _, fresh = copyData(if mode == "renew" then old.data else snapshot)
        local nextLease: Lease? = nil
        if mode ~= "release" then
            nextLease = {owner = owner, fence = fence, expiresAt = math.max(lease.expiresAt, now + ttl)}
        end
        return "ok", {format = "session-v1", revision = revision + 1, schemaVersion = schema, data = fresh, lease = nextLease}
    end)
end

function Session.Save(adapter: Adapter, handle: Handle, clock: Clock, ttl: number, data: {[any]: any}): SessionResult
    return mutateSession(adapter, handle, clock, ttl, "save", data)
end

function Session.Renew(adapter: Adapter, handle: Handle, clock: Clock, ttl: number): SessionResult
    return mutateSession(adapter, handle, clock, ttl, "renew", nil)
end

function Session.Release(adapter: Adapter, handle: Handle, clock: Clock, data: {[any]: any}): SessionResult
    return mutateSession(adapter, handle, clock, 0, "release", data)
end

Persistence.Session = table.freeze(Session)

-- Dependency-injected Roblox Standard DataStore bridge; no service acquisition,
-- player IDs, live requests or automatic retries occur at construction.
function Persistence.NewDataStoreAdapter(store: any, readOptions: any): Adapter
    assert(store ~= nil and readOptions ~= nil and readOptions.UseCache == false, "Uncached DataStoreGetOptions required")
    return {
        read = function(key: string): any
            assert(readOptions.UseCache == false, "Read cache must remain disabled")
            return store:GetAsync(key, readOptions)
        end,
        update = function(key: string, transform: (any) -> any): any
            local called = false
            local cancelled = false
            local value = store:UpdateAsync(key, function(current: any, info: any)
                called = true
                local candidate = transform(current)
                cancelled = candidate == nil
                if cancelled then return nil end
                if info then
                    return candidate, info:GetUserIds(), info:GetMetadata()
                end
                return candidate
            end)
            assert(called, "Backend did not invoke transform")
            -- A successful cancellation is normalized to nil even if the backend
            -- returns its old value; thrown service errors still propagate.
            if cancelled then return nil end
            return value
        end,
    }
end

return Persistence
