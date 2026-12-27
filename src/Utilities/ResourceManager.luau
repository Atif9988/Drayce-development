--!strict
-- Drayce Development
-- Lightweight resource management for Luau games.

local ResourceManager = {}

export type Manager = {
    Get: (Manager, string) -> number,
    Add: (Manager, string, number) -> number,
    CanAfford: (Manager, {[string]: number}) -> boolean,
    Spend: (Manager, {[string]: number}) -> boolean,
    GetAll: (Manager) -> {[string]: number}
}

-- Luau numbers use double precision; integer arithmetic is exact in this range.
local MAX_SAFE_INTEGER = 9007199254740991

local function isValidAmount(amount: number): boolean
    return type(amount) == "number"
        and amount >= 0
        and amount <= MAX_SAFE_INTEGER
        and amount % 1 == 0
end

function ResourceManager.new(initial: {[string]: number}?): Manager
    local resources: {[string]: number} = {}
    local manager = {} :: Manager

    if initial ~= nil then
        assert(type(initial) == "table", "Expected initial resources")
        for name, amount in pairs(initial) do
            assert(type(name) == "string", "Expected a resource name")
            assert(isValidAmount(amount), "Invalid initial amount")
            resources[name] = amount
        end
    end

    function manager.Get(_self: Manager, name: string): number
        assert(type(name) == "string", "Expected a resource name")
        return resources[name] or 0
    end

    function manager.Add(self: Manager, name: string, amount: number): number
        assert(isValidAmount(amount), "Invalid resource amount")

        local total = self:Get(name) + amount
        assert(isValidAmount(total), "Invalid resource total")

        resources[name] = total
        return total
    end

    function manager.CanAfford(self: Manager, cost: {[string]: number}): boolean
        if type(cost) ~= "table" then return false end
        for name, amount in pairs(cost) do
            if type(name) ~= "string" or not isValidAmount(amount) then
                return false
            end

            if self:Get(name) < amount then
                return false
            end
        end

        return true
    end

    function manager.Spend(self: Manager, cost: {[string]: number}): boolean
        if not self:CanAfford(cost) then
            return false
        end

        for name, amount in pairs(cost) do
            if amount > 0 then
                resources[name] = self:Get(name) - amount
            end
        end

        return true
    end

    function manager.GetAll(_self: Manager): {[string]: number}
        return table.clone(resources)
    end

    return manager
end

return ResourceManager
