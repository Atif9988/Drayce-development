# Local verification

Install standalone Luau 0.744 from the official release page:
https://github.com/luau-lang/luau/releases/tag/0.744

Extract the archive outside the repository and add its directory to PATH. From the repository root:

## Windows PowerShell

```powershell
$files = @(Get-ChildItem tests -Recurse -Filter '*.test.luau')
if ($files.Count -eq 0) { throw 'No tests found' }
foreach ($file in $files) {
    luau $file.FullName
    if ($LASTEXITCODE -ne 0) { throw "Failed: $($file.FullName)" }
}
```

## Bash

```bash
set -e
shopt -s globstar nullglob
files=(tests/**/*.test.luau)
(( ${#files[@]} > 0 ))
for file in "${files[@]}"; do luau "$file"; done
```

To run static analysis from the repository root (standalone runtime code and tests only):

```bash
luau-analyze src/Utilities/{TableUtils,Signal,RateLimiter,Retry,DataValidator,ResourceManager,Persistence}.luau tests/*.test.luau examples/standalone/*.luau benchmarks/*.luau
```

The brace expansion above is for Bash. In PowerShell, select the seven individual files (exclude init.luau). Roblox globals are not supplied by standalone analysis. The Studio smoke script must be run in Studio; it is deliberately not included in standalone test discovery.

Run the standalone example with `luau examples/standalone/purchase.luau` and the benchmark with `luau benchmarks/run.luau`. See [Packaging](PACKAGING.md) for the separate Roblox model and demo build.

The v0.5.1 candidate adds `tests/LifecycleCleanup.test.luau`, a standalone-only forced-GC reachability test. It is included in CLI/CI discovery, not the Roblox Studio-compatible suite. Do not emulate unsupported forced-GC operations in Studio. The other ten test files can be adapted to ModuleScript imports in a disposable unpublished test place; no live backend is required.
