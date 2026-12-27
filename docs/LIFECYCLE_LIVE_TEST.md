# Guarded isolated live lifecycle test

Pending live run. Separate test artifact, unarmed by default. No real player IDs, purchases, production data or deletion. Existing Session and Lifecycle APIs unchanged.

## Procedure

1. Extract the CI ZIP and open DrayceLifecycleLiveSandbox.rbxlx locally, without Play. In the existing isolated private published sandbox, disable old LiveTest and ContentionTest scripts. Replace the existing DrayceDevelopment package with the newly built package from this artifact and copy LifecycleLive into ServerScriptService. Keep one package only; no other project changes. Confirm defaults unarmed before any publish. Do not publish armed scripts.
2. Verify exact universe/place IDs, private access and enable Studio API access only for the isolated sandbox. In LifecycleLive lines 3–6 configure IDs, a fresh 8–24-character TEST_ID (letters, digits, hyphen or underscore), and PHASE "write". Use one Studio Play session with one player.
3. Start Play. Expect PlayerAdded acquire, autosave Coins=80/revision=2, renewal with higher expiry and unchanged data, then READY. Stop Play promptly after READY, not before. PlayerRemoving/BindToClose prepare final Coins=70 before closing; expect final snapshot confirmation and pending=0/failed=0/state=closed, followed by write passed.
4. In edit mode change PHASE to "read", leaving TEST_ID and IDs unchanged. Start a fresh Play session. Read-only inspection must confirm Coins=70, final stage, revision>=4 and no lease. Capture both outputs.
5. Stop Play, disable Studio API access, discard armed edits. Keep private sandbox for reuse.

Any failure, timeout or ambiguous outcome: stop, preserve evidence, do not restart write with same ID. No cleanup or automatic retries. First acquisition requires an atomically absent key. Test uses the dedicated DrayceV05LifecycleSandbox_v1 store. The scheduler uses real clocks and bounded shutdown; already yielding service calls cannot be cancelled. A close overlapping a write is deliberately treated as an invalid test run if the final snapshot cannot safely be admitted. A successful final read verifies the distinct final snapshot after fresh Play, not a hosted server crash or production recovery. CI checks generated source/guards, not actual Roblox execution.
