# Changelog

This file records meaningful changes. Unreleased entries describe proposed work, not a published version.

## Unreleased

### Fixed
- ResourceManager: reject amounts and resulting balances above 9,007,199,254,740,991 (2^53 - 1) to prevent unsafe integer arithmetic. This tightens the accepted input range; callers relying on larger balances must migrate to a suitable exact representation.

### Tests
- Cover the maximum safe balance, addition overflow without balance mutation, unsafe initial values and unaffordable multi-resource spending.

### Documentation
- Establish a prioritized v0.2.0 roadmap and release acceptance criteria.

## [0.1.0] - 2026-12-15

- Initial release of TableUtils, Signal, RateLimiter, Retry, DataValidator and ResourceManager.
- Standalone Luau runtime tests and GitHub Actions workflow.
- MIT license, installation instructions and contribution guidelines.

[0.1.0]: https://github.com/Atif9988/Drayce-development/releases/tag/v0.1.0
