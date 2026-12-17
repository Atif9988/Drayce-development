--!strict
-- Drayce Development
-- Unit tests for TableUtils.

local TableUtils = require("../src/Utilities/TableUtils")

-- Test entry counting
assert(TableUtils.Count({}) == 0)
assert(TableUtils.Count({10, 20, 30}) == 3)
assert(TableUtils.Count({a = 1, b = 2}) == 2)

-- Test empty tables
assert(TableUtils.IsEmpty({}) == true)
assert(TableUtils.IsEmpty({1}) == false)

-- Test deep copying
local original = {
    name = "Drayce",
    nested = {
        value = 100
    }
}

local copied = TableUtils.DeepCopy(original)

assert(copied ~= original)
assert(copied.nested ~= original.nested)
assert(copied.nested.value == 100)

copied.nested.value = 200
assert(original.nested.value == 100)

-- Test circular references
local circular: {[any]: any} = {}
circular.self = circular

local cloned = TableUtils.DeepCopy(circular)
assert(cloned.self == cloned)

-- Shared graph references and table keys retain identity within the copy.
local shared = {value = 1}
local graph: {[any]: any} = {a = shared, b = shared}
graph[shared] = graph
local graphCopy = TableUtils.DeepCopy(graph)
assert(graphCopy.a == graphCopy.b and graphCopy.a ~= shared)
assert(graphCopy[graphCopy.a] == graphCopy)
assert(graphCopy[shared] == nil)
assert(TableUtils.DeepCopy(42) == 42)
assert(TableUtils.DeepCopy(nil) == nil)
local meta = setmetatable({x = 1}, {__index = {virtual = 2}})
local plain = TableUtils.DeepCopy(meta)
assert(getmetatable(plain) == nil and plain.x == 1 and plain.virtual == nil)
local deep: any = {}
local cursor: any = deep
for _ = 1, 5000 do
    cursor.child = {}
    cursor = cursor.child
end
cursor.tail = true
local deepCopy: any = TableUtils.DeepCopy(deep)
for _ = 1, 5000 do deepCopy = deepCopy.child end
assert(deepCopy.tail == true)

print("All TableUtils tests passed!")
