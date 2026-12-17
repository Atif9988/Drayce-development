# Roblox Studio smoke test

Status: **PASS** — owner-operated Roblox Studio server smoke test, December 17, 2026.

1. Create an empty Baseplate place, with a Folder named DrayceUtilities under ServerScriptService.
2. Create six ModuleScripts in that folder with the names and source from src/Utilities.
3. Create a Script in the same folder and paste the contents of [studio-smoke.server.luau](studio-smoke.server.luau).
4. Start a Play session. Verify the server Output contains "Drayce Studio smoke passed" and no errors from this script.
5. Record the Studio version, commit SHA, date and result in the release PR. Stop the session.

Do not run this against a production place or copy proprietary code into the public repository. Standalone tests run independently through GitHub Actions. A successful smoke test is not full Roblox platform certification.

## Test record

- Date: 2026-12-17.
- Source revision instructed for import: `b690793da724f3278c3302bb0c8a50d7fc932fcf`.
- Environment: owner-operated Roblox Studio test place, server execution; exact Studio version and imported source hashes were not recorded.
- Evidence: owner-provided Output screenshots show `[PASS]` for TableUtils, Signal, RateLimiter, Retry, DataValidator and ResourceManager, followed by `Drayce Studio smoke passed` and `All 6 integration checks passed!`.
- Scope: basic runtime integration for six modules, not exhaustive platform compatibility, performance or multiplayer certification.
