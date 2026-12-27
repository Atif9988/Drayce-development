--!strict
-- Synchronous, ordered, fail-fast event dispatch.
local Signal = {}
type Callback = (...any) -> ()
type Listener = {callback: Callback?, owner: {Listener}?}

function Signal.new()
    local listeners: {Listener} = {}
    local signal = {}

    function signal:Connect(callback: Callback)
        assert(type(callback) == "function", "Expected a function")
        local listener: Listener = {callback = callback, owner = listeners}
        table.insert(listeners, listener)
        local connection = {}

        function connection:Disconnect()
            local owner = listener.owner
            if not owner then
                return
            end
            listener.owner = nil
            listener.callback = nil
            local index = table.find(owner, listener)
            if index then
                table.remove(owner, index)
            end
        end
        return connection
    end

    function signal:Fire(...: any)
        local snapshot = table.clone(listeners)
        for _, listener in ipairs(snapshot) do
            local callback = listener.callback
            if callback then
                callback(...)
            end
        end
    end

    function signal:DisconnectAll()
        for _, listener in ipairs(listeners) do
            listener.callback = nil
            listener.owner = nil
        end
        -- A long-lived signal need not retain its peak listener capacity.
        listeners = {}
    end

    return signal
end

return Signal
