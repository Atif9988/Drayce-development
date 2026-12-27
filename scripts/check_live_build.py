"""Verify the isolated test artifact is disabled by default, not the demo."""
from rojo_package import verify_place

source = verify_place(
    "DrayceDataStoreSandbox.rbxlx", "LiveTest", "examples/roblox/live-test.server.luau",
)
for marker in ("local EXPECTED_UNIVERSE_ID = 0", "local EXPECTED_PLACE_ID = 0", 'local TEST_ID = ""', "RunService:IsStudio()"):
    assert marker in source, marker
print("Isolated live test build verified (disabled by default)")
