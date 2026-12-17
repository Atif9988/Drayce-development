--!strict
-- Roblox package entry point. Standalone consumers import individual modules.
return table.freeze({
    TableUtils = require(script.TableUtils),
    Signal = require(script.Signal),
    RateLimiter = require(script.RateLimiter),
    Retry = require(script.Retry),
    DataValidator = require(script.DataValidator),
    ResourceManager = require(script.ResourceManager),
})
