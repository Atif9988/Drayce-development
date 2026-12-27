"""Ensure the separate player event example is local Studio only and memory backed."""
from rojo_package import verify_place

source = verify_place(
    "DrayceLifecycleEvents.rbxlx", "LifecycleEvents", "examples/roblox/lifecycle-events.server.luau",
)
for marker in ("RunService:IsStudio()", "game.GameId ~= 0", "game.PlaceId ~= 0", "Players.PlayerAdded:Connect", "Players.PlayerRemoving:Connect", "game:BindToClose", "manager.Pump"):
    assert marker in source, marker
assert "DataStoreService" not in source and "GetDataStore" not in source
print("Local-only lifecycle event example source verified")
