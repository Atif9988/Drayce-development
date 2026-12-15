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

print("All TableUtils tests passed!")
