# Next integration gate — independent Studio-server contention

Planned test, not executed. Use the same isolated private test universe only, a fresh synthetic key namespace, and two distinct Studio server processes. Do not run in an existing game, reuse the previous write-test ID, or reset a stored key. Keep API access off between test sessions. This gate tests Roblox's real backend from independent Studio server processes, not hosted production servers.

## Acceptance criteria

1. Process A acquires a fresh session with a unique owner, real Unix clock, bounded lease, and initial synthetic balance; confirms a conditional save.
2. Process B uses a different owner and confirms the active session is busy. It waits for real expiry without altering the clock or refreshing A's lease.
3. B takes ownership after expiry with a higher fence, retains A's last confirmed balance, and saves a new value.
4. A retains its original handle and attempts a stale conditional write after observing B's takeover. The protocol rejects it; inspect confirms B's data remains intact.
5. B releases with the final value; an uncached inspection confirms the record and no lease. Record independent process markers, actual timestamps, fences and revisions in both logs.
6. Stop on unknown or unexpected status; no blind retries or cleanup. Bounded polling and test deadlines are required. Disable API access after the test.

A dedicated guarded harness and manual launch procedure must be reviewed before this gate is executed. Two players in one Studio server are not two independent processes. If independent Studio instances cannot be used, do not mark this gate as passed; a separately reviewed private hosted test may be needed.

After this gate, design a serialized per-key lifecycle layer with fail-closed state, bounded read retries, renewal/autosave scheduling, disconnect handling and bounded shutdown. These are distinct from the existing low-level protocol; no production readiness claim.
