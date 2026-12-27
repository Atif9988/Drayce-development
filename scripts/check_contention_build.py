"""Check test-only package layout, exact sources and disabled configuration."""
from rojo_package import verify_place

source = verify_place(
    "DrayceContentionSandbox.rbxlx", "ContentionTest", "examples/roblox/contention.server.luau",
    modules={"ContentionHarness": "examples/standalone/ContentionHarness.luau"},
)
for marker in ("local EXPECTED_UNIVERSE_ID = 0", "local EXPECTED_PLACE_ID = 0", 'local TEST_ID = ""', 'local ROLE = ""', "RunService:IsStudio()"):
    assert marker in source
print("Guarded contention sandbox exact sources and disabled defaults verified")
