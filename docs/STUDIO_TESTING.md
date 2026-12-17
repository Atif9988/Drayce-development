# Roblox Studio smoke test

Status: procedure prepared; execution in a real Roblox Studio session has not been verified.

1. Create an empty Baseplate place, with a Folder named DrayceUtilities under ServerScriptService.
2. Create six ModuleScripts in that folder with the names and source from src/Utilities.
3. Create a Script in the same folder and paste the contents of studio-smoke.server.luau below.
4. Start a Play session. Verify the server Output contains "Drayce Studio smoke passed" and no errors from this script.
5. Record the Studio version, commit SHA, date and result in the release PR. Stop the session.

Do not run this against a production place or copy proprietary code into the public repository. Standalone tests run independently through GitHub Actions. A successful smoke test is not full Roblox platform certification.
