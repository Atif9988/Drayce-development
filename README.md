# Drayce Development

[![Luau Tests](https://github.com/Atif9988/Drayce-development/actions/workflows/tests.yml/badge.svg)](https://github.com/Atif9988/Drayce-development/actions/workflows/tests.yml)
![License](https://img.shields.io/badge/License-MIT-blue.svg)
![Language](https://img.shields.io/badge/Language-Luau-00A2FF)
![Status](https://img.shields.io/badge/Status-Early%20Development-orange)

An independent open-source Roblox and Luau development toolkit focused on reusable game systems, reliable software architecture, and developer productivity.

## Features

- Lightweight and modular architecture
- No external runtime dependencies
- Automated unit testing
- Reusable game development utilities
- MIT open-source licensing

## Available Modules

| Module | Description |
| --- | --- |
| TableUtils | Deep copying, table counting, and empty table detection |
| Signal | Synchronous custom events and listener management |
| RateLimiter | Token bucket request rate limiting |
| Retry | Configurable retry and error handling |
| DataValidator | Schema-based data validation |
| ResourceManager | Resource balances and affordability management |
| Persistence | Experimental single-key revision-checked persistence foundation |

## Installation

Download the importable model, demo place and checksum manifest from [v0.5.1 (experimental pre-release)](https://github.com/Atif9988/Drayce-development/releases/tag/v0.5.1), the newest experimental release. [v0.3.0](https://github.com/Atif9988/Drayce-development/releases/tag/v0.3.0) remains the latest regular release. See [GitHub Releases](https://github.com/Atif9988/Drayce-development/releases) for all versions, or build locally using [Packaging](docs/PACKAGING.md). The package is not published on Wally. v0.4.0 adds an experimental persistence module. [v0.5.0 experimental pre-release](https://github.com/Atif9988/Drayce-development/releases/tag/v0.5.0) introduces experimental session fencing and an injected Roblox DataStore adapter. The owner-operated v0.4.0 persistence and v0.5.0 session memory-only demos passed; a limited isolated live DataStore write/read test also passed. Owner-operated live two-role contention also passed with real expiry and stale-owner rejection. The experimental lifecycle coordinator adds bounded scheduling, autosave, renewal, disconnect and shutdown primitives. Owner-operated isolated live lifecycle logs passed autosave, renewal, close and fresh-session persistence verification. The Phase 7 audited candidate passed all ten standalone suites, both isolated CI jobs, the memory-only Studio demo, local player events, and updated isolated live session/lifecycle write and read tests; see the [roadmap](ROADMAP.md) and linked evidence. v0.5.1 is a published experimental reliability patch addressing migration conflicts, lifecycle cleanup, revision limits, resource accounting, fractional refills and package verification. Its audit, standalone regressions and isolated live session write/restart-read passed; repeated live lifecycle and contention verification is deferred for this experimental patch. Exact local source provenance, independent process identity, hosted-server behavior and production readiness are not verified. See its safety boundaries before use.

### Manual installation

1. Download or clone this repository.
2. Open Roblox Studio.
3. Create a ModuleScript for each required utility.
4. Copy the corresponding individual module from src/Utilities (omit init.luau for a plain Folder).
5. Require the ModuleScript from your game code.

## Quick Example

```lua
local ResourceManager = require(script.Parent.ResourceManager)

local resources = ResourceManager.new({
    Coins = 1000,
    Wood = 200
})

resources:Add("Coins", 500)

if resources:Spend({Coins = 300, Wood = 50}) then
    print("Purchase successful!")
end

print(resources:Get("Coins"))
```

## Documentation

- [API reference](docs/API.md)
- [Persistence design and safety boundaries](docs/PERSISTENCE.md)
- [Session safety](docs/SESSIONS.md) and [isolated live test procedure](docs/LIVE_TEST.md) and [contention test](docs/CONTENTION_TEST.md)
- [Lifecycle coordinator](docs/LIFECYCLE.md) and [live lifecycle test](docs/LIFECYCLE_LIVE_TEST.md)
- [Packaging](docs/PACKAGING.md) and [benchmarks](docs/BENCHMARKS.md)
- [Local verification](docs/TESTING.md)
- [Roblox Studio smoke test](docs/STUDIO_TESTING.md)
- [Development roadmap](ROADMAP.md) and [changelog](CHANGELOG.md)
- [Security policy](SECURITY.md) and [contribution guidelines](CONTRIBUTING.md)

## Testing

Every module includes dedicated unit tests.

GitHub Actions automatically discovers and executes
all test files using the standalone Luau CLI.

## Project Status

Early development.

The original six modules have been implemented and
have passed their runtime unit tests.

The published v0.2.0 expanded test coverage and API documentation. v0.3.0 adds packaging and reproducible benchmarks; its generated package demo also passed an owner-operated Studio server smoke test (see [Packaging](docs/PACKAGING.md)). All six utilities passed an owner-operated Roblox Studio smoke test on December 17, 2026; see the [test record](docs/STUDIO_TESTING.md) for scope and limitations. See the roadmap for release gates.

## Roadmap

- [x] Reusable table utilities
- [x] Custom event system
- [x] Rate limiting
- [x] Retry handling
- [x] Data validation
- [x] Resource management
- [x] Automated runtime testing
- [x] Static type verification
- [x] Roblox Studio smoke testing
- [x] Experimental persistence foundation (v0.4.0; mock-tested only)
- [x] Experimental session ownership and limited live DataStore tests (v0.5.0; experimental pre-release)
- [x] v0.5.1 reliability patch release (experimental pre-release)
- [ ] Production player lifecycle
- [x] Expanded API documentation
- [x] Reproducible benchmark harness
- [ ] Community-driven improvements

## AI-Assisted Development

This project uses AI-assisted development to explore
software architecture, implementation, testing,
debugging, and documentation.

## Contributing

Bug reports, feature suggestions, improvements,
and constructive feedback are welcome.

## License

Released under the MIT License.

## Maintainer

**Drayce (Atif Khan)**

Independent game developer and founder of Kingdom of Kinzo.

*Building better tools for better games.*
