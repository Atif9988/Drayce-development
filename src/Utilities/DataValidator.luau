--!strict
-- Lightweight flat schema validation; no sanitization or authorization.
local DataValidator = {}

export type Rule = {
    kind: string,
    required: boolean?,
    min: number?,
    max: number?,
    integer: boolean?
}
export type Schema = {[string]: Rule}
export type Options = {rejectUnknown: boolean?}

local function finite(value: any): boolean
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Raw reads cross a runtime-validated, dynamically keyed input boundary.
local function rawField(record: any, field: string): any
    return rawget(record, field)
end

local function validRule(rule: any): boolean
    if type(rule) ~= "table" then
        return false
    end
    local kind = rawField(rule, "kind")
    local required = rawField(rule, "required")
    local integer = rawField(rule, "integer")
    local minimum = rawField(rule, "min")
    local maximum = rawField(rule, "max")
    return type(kind) == "string" and #kind > 0
        and (required == nil or type(required) == "boolean")
        and (integer == nil or type(integer) == "boolean")
        and (minimum == nil or finite(minimum))
        and (maximum == nil or finite(maximum))
        and (minimum == nil or maximum == nil or minimum <= maximum)
        and (kind == "number" or (minimum == nil and maximum == nil and integer ~= true))
end

function DataValidator.Validate(data: any, schema: Schema, options: Options?): (boolean, {string})
    if type(schema) ~= "table" then
        return false, {"Expected a schema table"}
    end
    if options ~= nil and (type(options) ~= "table"
        or (rawField(options, "rejectUnknown") ~= nil and type(rawField(options, "rejectUnknown")) ~= "boolean")) then
        return false, {"Invalid validation options"}
    end

    local errors: {string} = {}
    for field, rule in pairs(schema) do
        if type(field) ~= "string" then
            table.insert(errors, "Invalid schema field: expected a string")
        elseif not validRule(rule) then
            table.insert(errors, field .. " has an invalid schema rule")
        end
    end
    if #errors > 0 then
        table.sort(errors)
        return false, errors
    end
    if type(data) ~= "table" then
        return false, {"Expected a table"}
    end

    for field, rule in pairs(schema) do
        local value = rawget(data, field)
        if value == nil then
            if rawField(rule, "required") then
                table.insert(errors, field .. " is required")
            end
            continue
        end

        if typeof(value) ~= rawField(rule, "kind") then
            table.insert(errors, field .. " has an invalid type")
            continue
        end

        if type(value) == "number" then
            if not finite(value) then
                table.insert(errors, field .. " must be finite")
                continue
            end
            local minimum: number? = rawField(rule, "min")
            local maximum: number? = rawField(rule, "max")
            if minimum ~= nil and value < minimum then
                table.insert(errors, field .. " is below minimum")
            end
            if maximum ~= nil and value > maximum then
                table.insert(errors, field .. " exceeds maximum")
            end
            if rawField(rule, "integer") and value % 1 ~= 0 then
                table.insert(errors, field .. " must be an integer")
            end
        end
    end
    if options and rawField(options, "rejectUnknown") then
        for field in pairs(data) do
            if type(field) ~= "string" then
                table.insert(errors, "Unknown non-string field")
            elseif rawget(schema, field) == nil then
                table.insert(errors, field .. " is unknown")
            end
        end
    end
    table.sort(errors)
    return #errors == 0, errors
end

return DataValidator
