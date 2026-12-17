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
luau-analyze src/Utilities/*.luau tests/*.test.luau
```

Roblox globals are not supplied by standalone analysis. The Studio smoke script must be run in Studio; it is deliberately not included in standalone test discovery.
