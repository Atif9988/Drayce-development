# Independent Studio-server contention — v0.5.0

The test harness is separate from the regular package and live write/read demo. It is disabled by default and not yet live-tested. Use only the existing isolated private DataStore sandbox, with synthetic records. Never use a production universe or previously used test ID. No real player data is involved.

## Setup

- Download the separate contention CI artifact and open it locally, without Play.
- Copy only the ContentionHarness ModuleScript and ContentionTest Script into the existing isolated sandbox's ServerScriptService. Alternatively copy their source from examples/standalone/ContentionHarness.luau and examples/roblox/contention.server.luau into identically named instances. Keep the existing DrayceDevelopment package (its source is unchanged).
- Disable the old LiveTest script. Leave ContentionTest defaults disabled and publish this update only to the private sandbox. Verify its universe/place IDs and private access. Open two independent Studio instances of that same published place, each in edit mode. Do not use a multi-client test with only one server.
- Configure the exact universe/place IDs, the same fresh 8–24 character TEST_ID, and ROLE "B" in one window and "A" in the other. These edits must remain local; never publish armed roles. Enable Studio API access only in this sandbox.
- Start B first, then A promptly in the other window. Keep both Play sessions running. B polls for A's save, checks busy before expiry, waits for the real 90-second lease expiry, takes over, saves and waits for A's acknowledgement. A retains its stale handle, tries one rejected write, checks B's record and creates a separate synthetic acknowledgement. B releases, A confirms final state. No clock acceleration.
- Capture both server Outputs including role, test ID, run GUID, timestamps, fences and revisions. Separate Studio windows/process evidence is necessary: GUIDs alone do not prove independent processes. Stop both on any error; do not repeat with the same ID. No automatic write retries, deletion, or cleanup. Disable API access afterward; discard armed local edits or reset configuration before saving.

## Acceptance

A: saved Coins=80 rev=2 fence=1; stale write rejected and B's Coins=60 rev=4 intact; observed final Coins=70 rev=5 no lease; role A passed.

B: active lease busy; real-time expiry takeover Coins=80 rev=3 fence=3; saved Coins=60 rev=4; released Coins=70 rev=5 no lease; role B passed.

Each process uses a 420-second polling deadline and stops on unexpected results; a single yielding backend call cannot be forcibly bounded by this deadline. B's lease lasts 120 seconds. Test ID must be fresh in the dedicated DrayceV05ContentionSandbox_v1 store. Keys intentionally retained. Do not restart an ambiguous write.

CI simulates orchestration using deterministic clocks and two coroutines, including a transport-error stop path. This simulation is not real independent-server evidence. The Studio test uses real DataStore requests and Unix time but is not a hosted production server test. Player lifecycle, autosave, shutdown and production safety remain unverified.
