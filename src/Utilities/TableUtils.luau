--!strict
-- Reusable table utilities. Copies plain table graphs without recursion.
local TableUtils = {}

function TableUtils.DeepCopy(source: any): any
    if type(source) ~= "table" then
        return source
    end
    local visited: {[any]: any} = {}
    local pending: {any} = {}
    local function copy(value: any): any
        if type(value) ~= "table" then
            return value
        end
        local existing = visited[value]
        if existing then
            return existing
        end
        local result = {}
        visited[value] = result
        table.insert(pending, value)
        return result
    end

    local result = copy(source)
    while #pending > 0 do
        local original = table.remove(pending)
        local target = visited[original]
        for key, item in pairs(original) do
            target[copy(key)] = copy(item)
        end
    end
    return result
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
