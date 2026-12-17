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

return Persistence
