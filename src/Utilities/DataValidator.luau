--!strict
-- Drayce Development
-- Lightweight schema-based data validation.

local DataValidator = {}

export type Rule = {
    kind: string,
    required: boolean?,
    min: number?,
    max: number?,
    integer: boolean?
}

export type Schema = {[string]: Rule}

function DataValidator.Validate(
    data: any,
    schema: Schema
): (boolean, {string})

    local errors: {string} = {}

    if type(data) ~= "table" then
        return false, {"Expected a table"}
    end

    for field, rule in pairs(schema) do
        local value = data[field]

        if value == nil then
            if rule.required then
                table.insert(errors, field .. " is required")
            end

            continue
        end

        if typeof(value) ~= rule.kind then
            table.insert(errors, field .. " has an invalid type")
            continue
        end

        if type(value) == "number" then
            if value ~= value or math.abs(value) == math.huge then
                table.insert(errors, field .. " must be finite")
                continue
            end

            if rule.min ~= nil and value < rule.min then
                table.insert(errors, field .. " is below minimum")
            end

            if rule.max ~= nil and value > rule.max then
                table.insert(errors, field .. " exceeds maximum")
            end

            if rule.integer and value % 1 ~= 0 then
                table.insert(errors, field .. " must be an integer")
            end
        end
    end

    table.sort(errors)

    return #errors == 0, errors
end

return DataValidator
