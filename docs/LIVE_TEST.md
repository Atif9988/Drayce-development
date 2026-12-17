# Isolated live DataStore integration test (v0.5.0)

This separate place is disabled by default and is **not** the normal demo. Do not open it inside an existing experience or publish over an existing game. No real player data, public access, credentials or Open Cloud key required.

1. Download and extract the separate CI artifact drayce-v0.5.0-live-test. Open DrayceDataStoreSandbox.rbxlx in Studio.
2. Publish as a **new private experience**, not another place in an existing universe. Name it Drayce DataStore Sandbox. Check that the new experience is private.
3. In Studio's edit-mode Command Bar, run `print(game.GameId, game.PlaceId)`. Both must be nonzero. Open ServerScriptService > LiveTest and set EXPECTED_UNIVERSE_ID and EXPECTED_PLACE_ID to those exact values. Set TEST_ID to a unique 8–24 character alphanumeric/hyphen/underscore value. Keep PHASE = "write".
4. Only in this new experience, open Game Settings > Security and enable Studio Access to API Services. Save.
5. Press F5, read server Output. Expect the four PASS lines and "Drayce live write phase passed". Stop immediately on any error or unknown outcome. Do not repeat the write phase with the same ID or delete/reset keys. A new ID requires an explicit new run after diagnosing the failure.
6. Stop Play, change PHASE to "read" while leaving the IDs unchanged, then start a fresh Play session. Expect persisted Coins=70 revision=5 and metadata pass. Read phase is read-only. Capture the output from both phases.
7. Stop and disable Studio API access in the test experience when done.

The write phase tests actual DataStore requests, cancellation, revision checks, save/renew, release, uncached read, and metadata preservation using synthetic records. Lease expiry is simulated using an injected advanced clock, not real independent server timing. The read phase checks storage across a new Studio Play session. This does not test two independent Roblox servers, request throttling, user-ID association, automatic saves, shutdown, or production readiness. Test keys intentionally remain in the isolated store; no automated removal.

Roblox docs: https://create.roblox.com/docs/cloud-services/data-stores and https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore.
