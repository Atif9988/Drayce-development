--!strict
-- Test-only orchestration. Uses real clocks in Studio; injected clocks in CI.
local Harness = {}
export type Environment = {
    persistence: any,
    adapter: any,
    key: string,
    owner: string,
    role: string,
    clock: () -> number,
    elapsed: () -> number,
    wait: (number) -> (),
    log: (string) -> (),
}

function Harness.Run(env: Environment)
    local P, adapter, key, owner = env.persistence, env.adapter, env.key, env.owner
    local S = P.Session
    local ackKey = key .. "-ack"
    local deadline = env.elapsed() + 420
    local function checkDeadline()
        assert(env.elapsed() < deadline, "Contention test deadline exceeded; stop, do not retry")
    end
    local function log(message: string)
        env.log(string.format("%s %s utc=%d %s", env.role, owner, env.clock(), message))
    end
    local function expect(result: any, status: string, label: string): any
        assert(result.status == status, label .. ": expected " .. status .. ", got " .. tostring(result.status) .. "; stop")
        -- A yielding request may finish late. Do not continue the scenario on its result.
        checkDeadline()
        return result.record
    end
    local function inspect(): any
        checkDeadline()
        local result = S.Inspect(adapter, key)
        if result.status == "missing" then return nil end
        return expect(result, "ok", "inspect")
    end
    local function ack(): any
        checkDeadline()
        local result = P.Read(adapter, ackKey)
        if result.status == "missing" then return nil end
        return expect(result, "ok", "ack read")
    end
    local function pause(seconds: number)
        checkDeadline()
        env.wait(seconds)
        checkDeadline()
    end
    -- Fail closed if a record changes unexpectedly between inspection and acquisition.
    local function guardedAcquire(predicate: (any, number) -> boolean, ttl: number, defaults: {[any]: any}): any
        checkDeadline()
        local sampledTime = 0
        local guarded = {
            read = adapter.read,
            update = function(k: string, transform: (any) -> any): any
                return adapter.update(k, function(raw: any): any
                    -- The guard and Acquire must agree on expiry, even across a second
                    -- boundary. Re-sample for each replay of the atomic callback.
                    checkDeadline()
                    sampledTime = env.clock()
                    assert(predicate(raw, sampledTime), "Unexpected record during acquisition")
                    return transform(raw)
                end)
            end,
        }
        return S.Acquire(guarded, key, owner, function() return sampledTime end, ttl, 1, defaults)
    end
    assert(env.role == "A" or env.role == "B", "Invalid role")
    log("started")
    if env.role == "A" then
        assert(inspect() == nil and ack() == nil, "Test ID already used")
        local a = expect(guardedAcquire(function(raw) return raw == nil end, 90, {Coins = 100, stage = "A-start", a = owner}), "ok", "A acquire")
        assert(a.revision == 1 and a.lease.fence == 1)
        local saved = expect(S.Save(adapter, assert(S.Handle(key, a)), env.clock, 90, {Coins = 80, stage = "A-saved", a = owner}), "ok", "A save")
        assert(saved.revision == 2 and saved.lease.owner == owner and saved.lease.fence == 1)
        local stale = assert(S.Handle(key, saved))
        log(string.format("[PASS] A saved Coins=80 rev=2 fence=1 expires=%d", saved.lease.expiresAt))
        local b: any = nil
        while not b do
            pause(5)
            local current = inspect()
            assert(current, "Session disappeared")
            if current.revision == 2 then
                assert(current.lease and current.lease.owner == owner and current.data.stage == "A-saved")
            elseif current.revision == 3 then
                assert(current.lease and current.lease.fence == 3 and current.lease.owner ~= owner and current.data.a == owner)
            elseif current.revision == 4 then
                assert(current.lease and current.lease.fence == 3 and current.lease.owner ~= owner
                    and current.lease.expiresAt > env.clock() and current.data.stage == "B-saved"
                    and current.data.a == owner and current.data.b == current.lease.owner and current.data.Coins == 60)
                b = current
            else
                error("Unexpected revision while A waited")
            end
        end
        checkDeadline()
        expect(S.Save(adapter, stale, env.clock, 90, {Coins = -999}), "lost", "A stale write")
        local after = inspect()
        assert(after and after.revision == 4 and after.lease and after.lease.owner == b.lease.owner
            and after.data.Coins == 60 and after.data.b == b.lease.owner)
        log("[PASS] A stale write rejected; B Coins=60 rev=4 intact")
        checkDeadline()
        expect(P.Create(adapter, ackKey, 1, {a = owner, b = b.lease.owner, fence = 3, revision = 4}), "ok", "A acknowledgement")
        while true do
            pause(5)
            local current = inspect()
            assert(current, "Session disappeared")
            if current.revision == 5 then
                assert(current.lease == nil and current.data.Coins == 70 and current.data.stage == "B-released"
                    and current.data.a == owner and current.data.b == b.lease.owner)
                log("[PASS] A observed final Coins=70 rev=5 no lease")
                break
            end
            assert(current.revision == 4 and current.lease and current.lease.owner == b.lease.owner
                and current.lease.expiresAt > env.clock(), "B did not release before expiry")
        end
    else
        assert(ack() == nil, "Test ID already acknowledged")
        local a: any = nil
        while not a do
            local current = inspect()
            if current then
                assert(current.lease and current.lease.fence == 1 and current.lease.owner ~= owner, "Unexpected initial owner")
                if current.revision == 1 then
                    assert(current.data.stage == "A-start" and current.data.Coins == 100)
                else
                    assert(current.revision == 2 and current.data.stage == "A-saved" and current.data.Coins == 80
                        and current.data.a == current.lease.owner)
                    a = current
                end
            end
            if not a then pause(5) end
        end
        local aOwner = a.lease.owner
        local expiry = a.lease.expiresAt
        local function expectedA(raw: any): boolean
            return type(raw) == "table" and raw.revision == 2 and type(raw.lease) == "table"
                and raw.lease.owner == aOwner and raw.lease.fence == 1 and raw.lease.expiresAt == expiry
        end
        assert(env.clock() < expiry, "Missed active lease; use a fresh test ID after diagnosis")
        expect(guardedAcquire(function(raw, now)
            return expectedA(raw) and now < expiry
        end, 120, {}), "busy", "B active lease")
        log(string.format("[PASS] B active lease busy; A expires=%d", expiry))
        while env.clock() < expiry do pause(2) end
        local b = expect(guardedAcquire(function(raw, now)
            return expectedA(raw) and now >= expiry
        end, 120, {}), "ok", "B takeover")
        assert(b.revision == 3 and b.lease.owner == owner and b.lease.fence == 3 and b.data.Coins == 80)
        log("[PASS] B real-time expiry takeover; Coins=80 rev=3 fence=3")
        checkDeadline()
        local saved = expect(S.Save(adapter, assert(S.Handle(key, b)), env.clock, 120,
            {Coins = 60, stage = "B-saved", a = aOwner, b = owner}), "ok", "B save")
        assert(saved.revision == 4 and saved.lease.fence == 3)
        log("[PASS] B saved Coins=60 rev=4")
        while true do
            checkDeadline()
            assert(env.clock() < saved.lease.expiresAt, "B lease expired before acknowledgement")
            local confirmation = ack()
            if confirmation then
                assert(confirmation.revision == 1 and confirmation.data.a == aOwner and confirmation.data.b == owner
                    and confirmation.data.fence == 3 and confirmation.data.revision == 4, "Unexpected acknowledgement")
                break
            end
            pause(5)
        end
        local final = expect(S.Release(adapter, assert(S.Handle(key, saved)), env.clock,
            {Coins = 70, stage = "B-released", a = aOwner, b = owner}), "ok", "B release")
        assert(final.revision == 5 and final.lease == nil)
        local confirmed = inspect()
        assert(confirmed and confirmed.revision == 5 and confirmed.lease == nil and confirmed.data.Coins == 70)
        log("[PASS] B released Coins=70 rev=5 no lease")
    end
    log("Drayce contention role " .. env.role .. " passed")
end

return Harness
