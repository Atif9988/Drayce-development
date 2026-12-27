--!strict
local Persistence = require("../src/Utilities/Persistence")
local function mock(): (Persistence.Adapter, {[string]: any}, {mode: string, calls: number})
    local values: {[string]: any} = {}
    local state = {mode = "normal", calls = 0}
    local adapter: Persistence.Adapter = {
        read = function(key)
            if state.mode == "read_error" then error("read error") end
            return values[key]
        end,
        update = function(key, transform)
            state.calls += 1
            if state.mode == "before_error" then error("before commit") end
            local nextValue = transform(values[key])
            if state.mode == "race" then
                values[key] = {revision = 2, schemaVersion = 1, data = {Coins = 99}}
                nextValue = transform(values[key])
            elseif state.mode == "repeat" then
                nextValue = transform(values[key])
            end
            if nextValue == nil then return nil end
            if state.mode == "alter_payload" then nextValue.data = {Coins = 35} end
            values[key] = nextValue
            if state.mode == "after_error" then error("response lost") end
            if state.mode == "bad_response" then return nil end
            return nextValue
        end,
    }
    return adapter, values, state
end

local a, stored, s = mock()
assert(Persistence.Read(a, "p").status == "missing")
local defaults = {Coins = 10, items = {"a", "b"}}
local created = Persistence.Create(a, "p", 1, defaults)
assert(created.status == "ok" and created.record and created.record.revision == 1)
defaults.Coins = 999
assert(stored.p.data.Coins == 10)
assert(Persistence.Create(a, "p", 1, {Coins = 0}).status == "conflict")
local read = Persistence.Read(a, "p")
assert(read.record)
read.record.data.Coins = 20
assert(stored.p.data.Coins == 10)
s.mode = "repeat"
local saved = Persistence.Save(a, "p", 1, 1, read.record.data)
assert(saved.status == "ok" and saved.record and saved.record.revision == 2)
saved.record.data.Coins = 777
assert(stored.p.data.Coins == 20)
assert(Persistence.Save(a, "p", 1, 1, {Coins = 1}).status == "conflict")
assert(Persistence.Save(a, "p", 2, 2, {}).status == "conflict")
assert(Persistence.Save(a, "missing", 1, 1, {}).status == "conflict")
local current = Persistence.Read(a, "p")
assert(current.record)
local migrated = Persistence.Migrate(a, "p", current.record, 3, {
    [1] = function(data) data.Gems = 0; return data end,
    [2] = function(data) data.Coins += 1; return data end,
})
assert(migrated.status == "ok" and migrated.record and migrated.record.schemaVersion == 3 and migrated.record.revision == 3)
assert(stored.p.data.Coins == 21 and stored.p.data.Gems == 0)
assert(current.record.data.Gems == nil)

-- Same revision and schema do not imply that a migration started from this key's data.
do
    local backend, values, mode = mock()
    local left = Persistence.Create(backend, "left", 1, {wallet = {Coins = 50}})
    local right = Persistence.Create(backend, "right", 1, {wallet = {Coins = 1000}})
    assert(left.record and right.record)
    local steps = {[1] = function(data: any)
        data.wallet.Gems = 0
        return data
    end}
    assert(Persistence.Migrate(backend, "right", left.record, 2, steps).status == "conflict")
    assert(values.right.data.wallet.Coins == 1000 and values.right.revision == 1)
    right.record.data.wallet.Coins = 7
    assert(Persistence.Migrate(backend, "right", right.record, 2, steps).status == "conflict")
    assert(values.right.data.wallet.Coins == 1000 and values.right.schemaVersion == 1)
    mode.mode = "repeat"
    assert(Persistence.Migrate(backend, "left", left.record, 2, steps).status == "ok")
    assert(values.left.data.wallet.Gems == 0 and left.record.data.wallet.Gems == nil)
end
assert(Persistence.Save(a, "p", 3, 1, {}).status == "conflict")
assert(Persistence.Migrate(a, "p", current.record, 2, {}).status == "invalid")
assert(Persistence.Migrate(a, "p", current.record, 2, {[1] = function() error("migration error") end}).status == "invalid")
assert(Persistence.Migrate(a, "p", current.record, 2, {[1] = function(data) return data end}).status == "conflict")

local b, records, state = mock()
assert(Persistence.Create(b, "x", 1, {}).status == "ok")
state.mode = "race"
assert(Persistence.Save(b, "x", 1, 1, {Coins = 2}).status == "conflict")
assert(records.x.data.Coins == 99)
state.mode = "after_error"
assert(Persistence.Save(b, "x", 2, 1, {Coins = 5}).status == "unknown")
assert(records.x.revision == 3 and records.x.data.Coins == 5)
state.mode = "normal"
assert(Persistence.Save(b, "x", 2, 1, {Coins = 0}).status == "conflict")
state.mode = "before_error"
assert(Persistence.Save(b, "x", 3, 1, {}).status == "unknown")
assert(records.x.revision == 3)
state.mode = "read_error"
assert(Persistence.Read(b, "x").status == "read_failed")
state.mode = "bad_response"
assert(Persistence.Save(b, "x", 3, 1, {}).status == "unknown")
state.mode = "normal"
records.bad = {revision = 1, schemaVersion = 1, data = {Coins = math.huge}}
assert(Persistence.Read(b, "bad").status == "corrupt")
assert(Persistence.Create(b, "bad", 1, {}).status == "corrupt")
assert(Persistence.Save(b, "bad", 1, 1, {}).status == "corrupt")
assert(records.bad.data.Coins == math.huge)

local cycle: any = {}
cycle.self = cycle
local shared = {}
local deep: any = {}
local cursor = deep
for _ = 1, 35 do cursor.child = {}; cursor = cursor.child end
local invalid: {any} = {
    cycle, {a = shared, b = shared}, {[2] = "sparse"}, {[1] = true, a = 1},
    {x = 0/0}, {x = function() end}, setmetatable({}, {}), deep,
    {x = string.rep("a", 200001)}, {x = string.char(255)},
}
local before = state.calls
for _, data in invalid do
    assert(Persistence.Create(b, "invalid", 1, data).status == "invalid")
end
assert(Persistence.Create(b, "", 1, {}).status == "invalid")
assert(Persistence.Create(b, "x", 0, {}).status == "invalid")
assert(Persistence.Save(b, "x", 0, 1, {}).status == "invalid")
assert(Persistence.Save(b, "x", 9007199254740991, 1, {}).status == "invalid")
assert(state.calls == before)
-- A malformed adapter may acknowledge correct headers but different data.
local altered, _, changeState = mock()
changeState.mode = "alter_payload"
assert(Persistence.Create(altered, "create", 1, {Coins = 100}).status == "unknown")
changeState.mode = "normal"
assert(Persistence.Create(altered, "save", 1, {Coins = 100}).status == "ok")
changeState.mode = "alter_payload"
assert(Persistence.Save(altered, "save", 1, 1, {Coins = 80}).status == "unknown")
changeState.mode = "normal"
local migrationBase = Persistence.Create(altered, "migrate", 1, {Coins = 100})
assert(migrationBase.record)
changeState.mode = "alter_payload"
assert(Persistence.Migrate(altered, "migrate", migrationBase.record, 2, {
    [1] = function(data) data.Gems = 1; return data end,
}).status == "unknown")
changeState.mode = "repeat"
local nested = Persistence.Create(altered, "nested", 1, {Coins = 100, items = {{name = "x", active = true}, {name = "y"}}})
assert(nested.status == "ok")
print("[PASS] Plain write confirmation rejects altered payloads with valid headers")
print("All Persistence tests passed!")
