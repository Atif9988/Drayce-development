# Isolated live DataStore integration test (v0.5.x)

This separate place is disabled by default and is **not** the normal demo. Do not open it inside an existing experience or publish over an existing game. No real player data, public access, credentials or Open Cloud key required.

1. Download and extract the separate CI artifact drayce-v0.5.1-live-test. Open DrayceDataStoreSandbox.rbxlx in Studio.
2. Publish as a **new private experience**, not another place in an existing universe. Name it Drayce DataStore Sandbox. Check that the new experience is private.
3. In Studio's edit-mode Command Bar, run `print(game.GameId, game.PlaceId)`. Both must be nonzero. Open ServerScriptService > LiveTest and set EXPECTED_UNIVERSE_ID and EXPECTED_PLACE_ID to those exact values. Set TEST_ID to a unique 8–24 character alphanumeric/hyphen/underscore value. Keep PHASE = "write".
4. Only in this new experience, open Game Settings > Security and enable Studio Access to API Services. Save.
5. Press F5, read server Output. Expect the four PASS lines and "Drayce live write phase passed". Stop immediately on any error or unknown outcome. Do not repeat the write phase with the same ID or delete/reset keys. A new ID requires an explicit new run after diagnosing the failure.
6. Stop Play, change PHASE to "read" while leaving the IDs unchanged, then start a fresh Play session. Expect persisted Coins=70 revision=5 and metadata pass. Read phase is read-only. Capture the output from both phases.
7. Stop and disable Studio API access in the test experience when done.

The write phase tests actual DataStore requests, cancellation, revision checks, save/renew, release, uncached read, and metadata preservation using synthetic records. Lease expiry is simulated using an injected advanced clock, not real independent server timing. The read phase checks storage across a new Studio Play session. This does not test two independent Roblox servers, request throttling, user-ID association, automatic saves, shutdown, or production readiness. Test keys intentionally remain in the isolated store; no automated removal.

Roblox docs: https://create.roblox.com/docs/cloud-services/data-stores and https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore.

## Recorded live verification — 2026-12-27 IST

Owner-provided Studio server Output screenshots for the separate sandbox built by [CI 50130459816](https://github.com/Atif9988/Drayce-development/actions/runs/50130459816), artifact 17151514075, commit `5ed0c2bd2b5987403ff08ad54e43d9b93f42aa1f`, showed:

- Write phase: four PASS lines covering live acquire/cancellation, save/renew/stale fencing (simulated clock), release/uncached read, metadata preservation, followed by the write phase pass.
- Fresh Play-session read: persisted Coins=70 and revision=5, persisted metadata, and the read phase pass.

Both outputs showed the same test ID and universe/place IDs; private experience identifiers are intentionally omitted from public documentation. The exact Studio build, local file hash, and API settings/privacy were not independently verified. This is evidence of a live single-server integration test, not independent-server contention, user-ID association, production reliability or full server shutdown recovery. The sandbox should have Studio API access disabled when testing ends. No test keys were removed by the harness.

Phase 7 hardening: the first session acquisition uses createOnly=true, so the atomic update rejects a reused synthetic record even if preflight read was stale or a callback is replayed. The earlier owner-operated live evidence predates this change.

## Phase 7 candidate live revalidation — 2026-12-28 IST

Owner-provided Studio server Output on 2026-12-28 IST shows final candidate live session write passed at 02:22:49.609, including acquire/cancellation, save/renew/stale fencing (simulated expiry), release/uncached read, and metadata preservation. Fresh read-only Play session passed at 02:23:41.426 with Coins=70, revision=5 and preserved metadata. Both outputs use the same fresh synthetic test ID and matching sandbox identifiers, omitted here. Candidate CI 52132075404, artifact 17984624959, source commit `e445d0d92a2225ceee54a765b25ab8b87abba4bb`. The create-only race regression passed in CI; this live run verifies normal integration, not a replay of the race. Exact imported local source hashes, Studio version and sandbox access settings not independently verified; no hosted-server or production-readiness claim.

## v0.5.1 targeted live revalidation — 2026-12-28 IST

Owner-provided Studio Output on 2026-12-28 IST confirms v0.5.1 isolated live session write passed at 03:23:10.816 (acquire/cancellation, save/renew/stale fencing with simulated expiry, release/uncached read, metadata preservation). Fresh Play-session read passed at 03:23:45.616, Coins=70, revision=5, metadata preserved. Both phases used the same fresh synthetic ID. The initial safety-guard refusal occurred before any backend operation; configuration was checked before the successful write. Reference [CI 52175574278](https://github.com/Atif9988/Drayce-development/actions/runs/52175574278), artifact 18001878900, commit `a9384d777d97b4b74b4b3977714a95b524d7fe0a`. Owner imported the package and test script into the existing isolated private sandbox; exact executed local source hashes, Studio version and access settings not independently verified. Owner elected to defer repeated live lifecycle and contention tests for this experimental patch; deterministic regressions and reported local Studio audit cover those changes, not live revalidation. Hosted-server, crash recovery and production readiness remain unverified.
