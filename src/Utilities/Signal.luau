--!strict
-- Drayce Development
-- Lightweight synchronous event handling for Luau.

local Signal = {}

type Listener = {
    callback: (...any) -> (),
    connected: boolean
}

function Signal.new()
    local listeners: {Listener} = {}
    local signal = {}

    function signal:Connect(callback: (...any) -> ())
        assert(type(callback) == "function", "Expected a function")

        local listener: Listener = {
            callback = callback,
            connected = true
        }

        table.insert(listeners, listener)

        local connection = {}

        function connection:Disconnect()
            if not listener.connected then
                return
            end

            listener.connected = false

            local index = table.find(listeners, listener)

            if index then
                table.remove(listeners, index)
            end
        end

        return connection
    end

    function signal:Fire(...: any)
        local snapshot = table.clone(listeners)

        for _, listener in ipairs(snapshot) do
            if listener.connected then
                listener.callback(...)
            end
        end
    end

    function signal:DisconnectAll()
        for _, listener in ipairs(listeners) do
            listener.connected = false
        end

        table.clear(listeners)
    end

    return signal
end

return Signal
