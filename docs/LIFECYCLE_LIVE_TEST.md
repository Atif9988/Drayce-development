# Guarded isolated live lifecycle test

Owner-operated live write and fresh-session read passed on 2026-12-27 IST; see evidence below. Separate test artifact, unarmed by default. No real player IDs, purchases, production data or deletion. Existing Session and Lifecycle APIs unchanged.

## Procedure

1. Extract the CI ZIP and open DrayceLifecycleLiveSandbox.rbxlx locally, without Play. In the existing isolated private published sandbox, disable old LiveTest and ContentionTest scripts. Replace the existing DrayceDevelopment package with the newly built package from this artifact and copy LifecycleLive into ServerScriptService. Keep one package only; no other project changes. Confirm defaults unarmed before any publish. Do not publish armed scripts.
2. Verify exact universe/place IDs, private access and enable Studio API access only for the isolated sandbox. In LifecycleLive lines 3–6 configure IDs, a fresh 8–24-character TEST_ID (letters, digits, hyphen or underscore), and PHASE "write". Use one Studio Play session with one player.
3. Start Play. Expect PlayerAdded acquire, autosave Coins=80/revision=2, renewal with higher expiry and unchanged data, then READY. Stop Play promptly after READY, not before. PlayerRemoving/BindToClose prepare final Coins=70 before closing; expect final snapshot confirmation and pending=0/failed=0/state=closed, followed by write passed.
4. In edit mode change PHASE to "read", leaving TEST_ID and IDs unchanged. Start a fresh Play session. Read-only inspection must confirm Coins=70, final stage, revision>=4 and no lease. Capture both outputs.
5. Stop Play, disable Studio API access, discard armed edits. Keep private sandbox for reuse.

Any failure, timeout or ambiguous outcome: stop, preserve evidence, do not restart write with same ID. No cleanup or automatic retries. First acquisition requires an atomically absent key. Test uses the dedicated DrayceV05LifecycleSandbox_v1 store. The scheduler uses real clocks and bounded shutdown; already yielding service calls cannot be cancelled. A close overlapping a write is deliberately treated as an invalid test run if the final snapshot cannot safely be admitted. A successful final read verifies the distinct final snapshot after fresh Play, not a hosted server crash or production recovery. CI checks generated source/guards, not actual Roblox execution.

## Recorded live evidence

Owner-provided Studio logs on 2026-12-27 IST confirm live acquisition at 20:44:55, autosave Coins=80/revision=2 at 20:45:07, renewal revision=3 at 20:45:18, PlayerRemoving and final snapshot at 20:45:23, closed/pending=0/failed=0 at 20:45:24, and fresh Play-session uncached read Coins=70/revision=4/no lease at 20:46:37. Reference [CI 52126206538](https://github.com/Atif9988/Drayce-development/actions/runs/52126206538), artifact 17982618247, commit `1431a03bcabd7fb712f6c492cf77807f6817594b`. Initial run failed before acquisition with missing Lifecycle export; owner used Codex to troubleshoot the local sandbox and reran with a fresh synthetic test ID. Exact local repair, source hash and Studio version were not independently verified; successful logs are consistent with the reference harness, not proof of byte-identical local code. Hosted-server behavior, crash recovery, real-player privacy association and production readiness remain unverified.
