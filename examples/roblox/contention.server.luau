--!strict
-- Test only; keep disabled until explicitly configured in the private sandbox.
local EXPECTED_UNIVERSE_ID = 0
local EXPECTED_PLACE_ID = 0
local TEST_ID = ""
local ROLE = ""

local RunService = game:GetService("RunService")
if not RunService:IsStudio() or EXPECTED_UNIVERSE_ID <= 0 or EXPECTED_PLACE_ID <= 0
    or game.GameId ~= EXPECTED_UNIVERSE_ID or game.PlaceId ~= EXPECTED_PLACE_ID
    or #TEST_ID < 8 or #TEST_ID > 24 or not string.match(TEST_ID, "^[%w_-]+$")
    or (ROLE ~= "A" and ROLE ~= "B") then
    warn("Drayce contention test disabled: configure only in the isolated private sandbox")
    return
end

local P = require(script.Parent.DrayceDevelopment).Persistence
local Harness = require(script.Parent.ContentionHarness)
local options = Instance.new("DataStoreGetOptions")
options.UseCache = false
local store = game:GetService("DataStoreService"):GetDataStore("DrayceV05ContentionSandbox_v1")
local owner = game:GetService("HttpService"):GenerateGUID(false)
print("Drayce contention", ROLE, TEST_ID, "Universe", game.GameId, "Place", game.PlaceId, "JobId", game.JobId, "Run", owner)
Harness.Run({
    persistence = P,
    adapter = P.NewDataStoreAdapter(store, options),
    key = "cont-" .. TEST_ID,
    owner = owner,
    role = ROLE,
    clock = os.time,
    elapsed = time,
    wait = function(seconds: number) task.wait(seconds) end,
    log = print,
})
