--!strict
-- Drayce Development
-- Reusable table utilities for Roblox developers.

local TableUtils = {}

function TableUtils.DeepCopy(source: any): any
    local visited: {[any]: any} = {}

    local function copy(value: any): any
        if type(value) ~= "table" then
            return value
        end

        if visited[value] then
            return visited[value]
        end

        local result = {}
        visited[value] = result

        for key, item in pairs(value) do
            result[copy(key)] = copy(item)
        end

        return result
    end

    return copy(source)
end

function TableUtils.Count(source: {[any]: any}): number
    local count = 0

    for _ in pairs(source) do
        count += 1
    end

    return count
end

function TableUtils.IsEmpty(source: {[any]: any}): boolean
    return next(source) == nil
end

return TableUtils
