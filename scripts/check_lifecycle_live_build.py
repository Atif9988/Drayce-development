"""Check isolated lifecycle test build and default guards, not live execution."""
from rojo_package import verify_place

source = verify_place(
    "DrayceLifecycleLiveSandbox.rbxlx", "LifecycleLive", "examples/roblox/lifecycle-live.server.luau",
)
for marker in ('local EXPECTED_UNIVERSE_ID = 0', 'local EXPECTED_PLACE_ID = 0', 'local TEST_ID = ""',
               'RunService:IsStudio()', 'DrayceV05LifecycleSandbox_v1', 'options.UseCache = false',
               'assert(raw == nil', 'Players.PlayerRemoving:Connect', 'game:BindToClose'):
    assert marker in source, marker
print("Guarded live lifecycle test source verified (unarmed by default)")
