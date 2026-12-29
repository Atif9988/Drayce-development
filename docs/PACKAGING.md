# Installation and packaging (v0.5.1 experimental pre-release)

Download the published [v0.5.1 experimental pre-release](https://github.com/Atif9988/Drayce-development/releases/tag/v0.5.1) from GitHub. It includes `DrayceDevelopment.rbxm`, `DrayceDevelopmentDemo.rbxlx` and the `SHA256SUMS` manifest; verify both downloadable files against the manifest before importing. v0.3.0 remains the latest regular release. Check [GitHub Releases](https://github.com/Atif9988/Drayce-development/releases) for other versions. v0.5.0 adds experimental session operations to Persistence, with limited isolated live write/restart-read verification completed; owner-operated two-role contention passed; independent process identity and hosted-server behavior remain unverified. Wally is not published. v0.5.0 was published as an experimental pre-release on 2026-12-28 IST; v0.5.1 was published as an experimental reliability patch on 2026-12-28 IST.

## Manual installation

The six original ModuleScripts remain supported; v0.4.0 adds experimental Persistence. Copy them from src/Utilities; omit init.luau for a plain Folder. Do not copy the source into proprietary projects before reviewing it.

## Rojo model build

Install Rojo 7.7.0 from https://github.com/rojo-rbx/rojo/releases/tag/v7.7.0. From the repository root:

```sh
mkdir -p build
rojo build default.project.json -o build/DrayceDevelopment.rbxm
rojo build demo.project.json -o build/DrayceDevelopmentDemo.rbxlx
```

On Windows PowerShell, create the output directory with `New-Item -ItemType Directory -Force build`. Import the .rbxm as a model into ServerScriptService in a separate test place. Require the root ModuleScript:

```lua
local Toolkit = require(game:GetService("ServerScriptService").DrayceDevelopment)
local wallet = Toolkit.ResourceManager.new({Coins = 10})
assert(wallet:Spend({Coins = 1}))
```

The workflow also creates a downloadable CI artifact (on successful builds, retained for 14 days). It contains exactly the binary model, demo place and SHA256SUMS for both files, not a registry release. Extract before opening. Match the workflow's source commit and verify the hashes before attaching files to a GitHub release. The checksum file is generated in the distributable build job, not the Wally job.

Alternatively open the generated demo place and press Play; expect "Drayce package demo passed" and "Drayce persistence mock demo passed" in server Output. Also expect `Drayce session mock demo passed` and `Drayce lifecycle mock demo passed`. These checks use memory only. Do not sync the demo project into an existing game.

A separate local-only player-event example (`DrayceLifecycleEvents.rbxlx`) demonstrates host scheduling and player event callbacks with memory storage. Do not publish this place or enable API services. See [Lifecycle](LIFECYCLE.md).

### v0.5.1 release verification

[Main CI 52177398044](https://github.com/Atif9988/Drayce-development/actions/runs/52177398044) passed for tag commit `1ccf445310982200bdefdc37e7bd0e5ad26e7c6b`. The published pre-release contains all three release assets. Owner-reported downloaded SHA-256 hashes matched the GitHub release asset digests:

- `DrayceDevelopment.rbxm`: `0a6b56d283532f53c8aba56052d0a72fbb1db263f800bc4ddc9a24d7ddca974e`
- `DrayceDevelopmentDemo.rbxlx`: `d68bdc18eb45d3b7443602d43aea7acaade2a962b2cf3b2b49ae77fcde1231bb4`

These checks establish release-file integrity, not production readiness.

### v0.5.1 candidate verification

Owner-provided Studio Output on 2026-12-28 IST confirms v0.5.1 isolated live session write passed at 03:23:10.816 (acquire/cancellation, save/renew/stale fencing with simulated expiry, release/uncached read, metadata preservation). Fresh Play-session read passed at 03:23:45.616, Coins=70, revision=5, metadata preserved. Both phases used the same fresh synthetic ID. The initial safety-guard refusal occurred before any backend operation; configuration was checked before the successful write. Reference [CI 52175574278](https://github.com/Atif9988/Drayce-development/actions/runs/52175574278), artifact 18001878900, commit `a9384d777d97b4b74b4b3977714a95b524d7fe0a`. Owner imported the package and test script into the existing isolated private sandbox; exact executed local source hashes, Studio version and access settings not independently verified. Owner elected to defer repeated live lifecycle and contention tests for this experimental patch; deterministic regressions and reported local Studio audit cover those changes, not live revalidation. Hosted-server, crash recovery and production readiness remain unverified.

Owner-supplied independent audit of published v0.5.0 identified twelve defects (one high, five medium, six low; no critical identified within scope). Fix commit `9e0a85a978c2de9410929bb2e532313768fa99c9`, [PR #5](https://github.com/Atif9988/Drayce-development/pull/5), [CI 52174680641](https://github.com/Atif9988/Drayce-development/actions/runs/52174680641): eleven standalone suites and static analysis of 21 files passed; both CI jobs passed. The audit reports ten Studio-compatible suites, memory-only demos and events, forced-GC cleanup checks, rejection of four intentionally incomplete sandbox builds, and no Gitleaks pattern matches across fetched history/proposed changes and 284 distinct file versions. Local audit execution, exact Studio/runtime provenance and credential scan are not independently reproduced here; pattern scanning is not proof of absence of secrets. No live DataStore or hosted-server tests were performed by that audit.

### Recorded Studio verification — v0.5.0

- Owner-provided Studio server Output on 2026-12-28 IST shows final candidate live lifecycle acquisition at 02:28:06.840, autosave Coins=80/revision=2 at 02:28:18.257, renewal revision=3 at 02:28:29.306, final snapshot and close requested at 02:28:34.286, and write passed with pending=0, failed=0, state=closed at 02:28:35.391. Fresh Play-session read at 02:30:19.640 confirmed Coins=70, revision=4, no lease and read passed. Candidate CI 52132075404, lifecycle live artifact 17985501163, source commit `e445d0d92a2225ceee54a765b25ab8b87abba4bb`; matching package imported from the session artifact by owner. The older LiveTest read-only script also ran during write and final read (separate store/key, no mutation). An intervening read attempt logged only LiveTest and is not counted as lifecycle evidence. This configuration deviation is recorded; the lifecycle assertions and fresh read independently passed. Exact imported source hashes, executed bytes, Studio version and access settings not independently verified. No hosted-server, crash recovery or production readiness claim.

- Owner-provided Studio server Output on 2026-12-28 IST shows final candidate live session write passed at 02:22:49.609, including acquire/cancellation, save/renew/stale fencing (simulated expiry), release/uncached read, and metadata preservation. Fresh read-only Play session passed at 02:23:41.426 with Coins=70, revision=5 and preserved metadata. Both outputs use the same fresh synthetic test ID and matching sandbox identifiers, omitted here. Candidate CI 52132075404, artifact 17984624959, source commit `e445d0d92a2225ceee54a765b25ab8b87abba4bb`. The create-only race regression passed in CI; this live run verifies normal integration, not a replay of the race. Exact imported local source hashes, Studio version and sandbox access settings not independently verified; no hosted-server or production-readiness claim.

- Owner-provided Studio server Output on 2026-12-28 IST shows the updated memory-only player-event example acquired a synthetic record at 02:14:31.436, confirmed autosave at 02:14:41.142, requested close on PlayerRemoving at 02:14:51.193, and reported BindToClose pending=0, failed=0 at 02:14:51.194. Candidate CI 52132075404, artifact 17985146680, source commit `e445d0d92a2225ceee54a765b25ab8b87abba4bb`. This verifies owner-operated local event integration after Phase 7 changes, not live backend behavior. Exact event artifact local hash and Studio version not independently recorded.

- Owner-provided PowerShell Get-FileHash output matched both SHA-256 hashes emitted by CI 52132075404 for candidate artifact 17985146673: DrayceDevelopment.rbxm `8d92e063c5806b00dbd005999a68b442f5b127ccf01d5b1b5451d6ab4618e103`; DrayceDevelopmentDemo.rbxlx `a77f8e107ede29ff0022e4b2d42c6abba264a183edb4fc0181a3f5bac2f2646e`. Both candidate downloads were verified against the CI log by owner-reported hashes; the subsequent published v0.5.0 tag and both uploaded file digests matched the main CI build.

- Owner-provided Studio Output on 2026-12-27 IST at 21:17:53 confirms all four final candidate memory-only demos passed: package, plain persistence, session fencing and lifecycle (autosave/renewal, disconnect/release, uncertain-write quarantine, shutdown). Candidate [CI 52132075404](https://github.com/Atif9988/Drayce-development/actions/runs/52132075404), artifact 17985146673, commit `e445d0d92a2225ceee54a765b25ab8b87abba4bb`. A later built-in Studio StartPage SSL request failure was unrelated to the completed mock tests. The exact Studio version has not been verified. Subsequent owner-reported downloaded file hashes matched CI (see below). Earlier live evidence predates Phase 7 changes; subsequent candidate live revalidation is recorded above.

- Owner-provided Studio logs on 2026-12-27 IST confirm live acquisition at 20:44:55, autosave Coins=80/revision=2 at 20:45:07, renewal revision=3 at 20:45:18, PlayerRemoving and final snapshot at 20:45:23, closed/pending=0/failed=0 at 20:45:24, and fresh Play-session uncached read Coins=70/revision=4/no lease at 20:46:37. Reference [CI 52126206538](https://github.com/Atif9988/Drayce-development/actions/runs/52126206538), artifact 17982618247, commit `1431a03bcabd7fb712f6c492cf77807f6817594b`. Initial run failed before acquisition with missing Lifecycle export; owner used Codex to troubleshoot the local sandbox and reran with a fresh synthetic test ID. Exact local repair, source hash and Studio version were not independently verified; successful logs are consistent with the reference harness, not proof of byte-identical local code. Hosted-server behavior, crash recovery, real-player privacy association and production readiness remain unverified.

- Owner-provided Studio server Output on 2026-12-27 IST showed PlayerAdded opening a synthetic record at 20:23:35.864, autosave confirmed at 20:23:45.088, PlayerRemoving requested close at 20:23:49.584 and BindToClose reported pending=0, failed=0 at 20:23:49.995. Earlier screenshot also showed successful admission/autosave. [CI 52124060783](https://github.com/Atif9988/Drayce-development/actions/runs/52124060783), artifact 17981961634, commit `12161666b88f99a221704e4df61b17186de69081`. Local memory-only event example; no live backend or independent local file hash/Studio build verification.

- Owner-provided Roblox Studio server Output on 2026-12-27 IST at 20:18:34 confirmed the original package, persistence, session and all four lifecycle mock checks (autosave/renewal, disconnect/final release, uncertain write quarantine, shutdown admission/failure reporting), ending in `Drayce lifecycle mock demo passed`. Build [CI 52124060783](https://github.com/Atif9988/Drayce-development/actions/runs/52124060783), artifact 17982221352, commit `12161666b88f99a221704e4df61b17186de69081`. Memory-only storage and injected clock; exact Studio version and local file hash not independently recorded. Actual player-event and live lifecycle tests were pending at that point.

- Owner-operated session mock passed 2026-12-18 IST using [CI artifact 17141997728](https://github.com/Atif9988/Drayce-development/actions/runs/50111588015/artifacts/17141997728), commit `d9a71c16a4af945dd70e655dcce196644466f50f`.
- All three session checks and both earlier demos passed in server Output. Memory only; no live DataStore test.
- Separate guarded [live integration harness](LIVE_TEST.md) is not part of the regular model/demo distribution. On 2026-12-27 IST, the owner-operated live write and fresh Play-session read passed (Coins=70, revision=5, metadata preserved). A separate owner-operated live two-role contention test also passed real expiry and stale owner rejection, final Coins=70, revision=5, no lease. See [evidence and limitations](CONTENTION_TEST.md).

### Recorded Studio verification — v0.4.0

- Date: 2026-12-17.
- Test build: [CI run 50103252016](https://github.com/Atif9988/Drayce-development/actions/runs/50103252016), artifact 17139796393, commit `ad81b190d1d7f508ab854091034a228654d2bf4d`.
- Owner-provided server Output showed the original demo and all three persistence checks passed, followed by `Drayce persistence mock demo passed`.
- Memory-only backend; exact Studio build and local hash not recorded. Live DataStore behavior was not tested.

### Recorded Studio verification — v0.3.0

- Date: 2026-12-17.
- Test build: CI run [50094630745](https://github.com/Atif9988/Drayce-development/actions/runs/50094630745), artifact `drayce-v0.3.0-development`, commit `43483dbff5721da824d50ea425f4d94033090202`.
- Evidence: owner-provided Roblox Studio server Output screenshot shows `Balance: 80`, `Balance: 70`, and `Drayce package demo passed`.
- Result: PASS for the generated demo and its package entry point. Exact Studio build, local file hash, independent binary-model import and real multiplayer performance were not recorded.

## Wally (not published)

The proposed package coordinate is `atif9988/drayce-development@0.5.1`. Its namespace ownership and registry availability are not yet verified. The manifest deliberately has `private = true` to prevent accidental publishing. The modules have no package dependencies. Before publishing, verify namespace ownership, package archive contents, Rojo package import and owner approval. Do not instruct users to install the coordinate until publication is confirmed.

With Wally 0.3.2 installed, inspect a local archive without publishing:

```sh
wally package --output build/drayce-development.zip
```

CI uses the pinned Wally 0.3.2 official release asset for local packaging; GitHub did not expose a published SHA-256 digest for that older asset, so its integrity is not independently checksum-verified. Wally runs in a separate compatibility job on its own fresh runner and checkout, with read-only repository access, no shared caches and no artifact upload or download. It cannot write to the distributable build job's workspace. No Wally credentials or publish command are used. Isolation reduces artifact contamination risk but does not authenticate the Wally executable. The archive check enforces an exact allowlist and compares packaged source bytes with the checkout; Rojo builds the extracted archive separately.

Wally release page: https://github.com/UpliftGames/wally/releases/tag/v0.3.2

## Standalone Luau

Use the individual module paths; the package entry point uses Roblox Instance-based require and is not a standalone CLI module. See the standalone purchase example and local testing guide.
