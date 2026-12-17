--!strict
-- Drayce Development
-- Unit tests for the DataValidator module.

local DataValidator = require("../src/Utilities/DataValidator")

local schema: DataValidator.Schema = {
    Coins = {
        kind = "number",
        required = true,
        min = 0,
        max = 1000000,
        integer = true
    },
    Level = {
        kind = "number",
        required = true,
        min = 1,
        integer = true
    },
    Username = {
        kind = "string",
        required = true
    },
    Premium = {
        kind = "boolean",
        required = false
    }
}

local function playerData(coins: any): {[string]: any}
    return {
        Coins = coins,
        Level = 10,
        Username = "Drayce"
    }
end

-- Test valid data
local valid, errors = DataValidator.Validate(
    playerData(500), schema
)

assert(valid == true)
assert(#errors == 0)

-- Test missing required fields
assert(not DataValidator.Validate({}, schema))

-- Test invalid data types
assert(not DataValidator.Validate(playerData("500"), schema))

-- Test minimum limits
assert(not DataValidator.Validate(playerData(-100), schema))

-- Test maximum limits
assert(not DataValidator.Validate(playerData(1000001), schema))

-- Test integer validation
assert(not DataValidator.Validate(playerData(10.5), schema))

-- Test NaN rejection
assert(not DataValidator.Validate(playerData(0 / 0), schema))

-- Test infinity rejection
assert(not DataValidator.Validate(playerData(math.huge), schema))
assert(not DataValidator.Validate(playerData(-math.huge), schema))

-- Test boundary values
assert((DataValidator.Validate(playerData(0), schema)))
assert((DataValidator.Validate(playerData(1000000), schema)))

-- Test optional boolean
local data = playerData(500)
data.Premium = false

assert((DataValidator.Validate(data, schema)))

data.Premium = true

assert((DataValidator.Validate(data, schema)))

-- Test invalid input
assert(not DataValidator.Validate(nil, schema))
assert(not DataValidator.Validate("invalid", schema))

-- Test error reporting
local accepted, issues = DataValidator.Validate({}, schema)

assert(accepted == false)
assert(#issues == 3)

-- Strict mode is opt-in; raw fields cannot be supplied through metatables.
local flat: DataValidator.Schema = {count = {kind = "number", required = true}}
assert((DataValidator.Validate({count = 1, extra = true}, flat)))
local strictOK, strictErrors = DataValidator.Validate({count = 1, z = 1, a = 2}, flat, {rejectUnknown = true})
assert(not strictOK and #strictErrors == 2)
assert(strictErrors[1] == "a is unknown" and strictErrors[2] == "z is unknown")
assert(not DataValidator.Validate({count = 1, [1] = true}, flat, {rejectUnknown = true}))
assert(not DataValidator.Validate(setmetatable({}, {__index = {count = 1}}), flat))
assert(not DataValidator.Validate({}, {x = {kind = "number", min = 5, max = 1}}))
assert(not DataValidator.Validate({}, {x = {kind = "number", min = 0 / 0}}))
assert(not DataValidator.Validate({}, {x = {kind = "string", min = 1}}))
assert(not DataValidator.Validate({}, {x = false} :: any))
assert(not DataValidator.Validate({}, {x = {kind = ""}}))
assert(not DataValidator.Validate({}, {[1] = {kind = "number"}} :: any))
assert(not DataValidator.Validate({}, flat, {rejectUnknown = 1} :: any))

print("All DataValidator tests passed!")
