# Benchmark methodology

From the repository root with Luau 0.744 installed, run:

```sh
luau benchmarks/run.luau
```

Each case runs 10,000 operations, one warm-up and five measured trials. The harness reports median elapsed milliseconds and median net Lua heap change in KiB (gcinfo). Net heap change is affected by garbage collection and can be negative; it is not peak memory or allocation volume. Timing includes workload setup where shown, assertions and host overhead.

Compare only runs with the same Luau version, hardware, operating system and workload. Record the commit and environment. CI runs this as an informational smoke check; no fixed wall-clock performance threshold or claim of speedup. Real Roblox client/server performance and long-running memory behavior require separate profiling.

The six workloads are deep copy of a small nested graph, firing ten listeners, a single-key rate-limit burst, successful retry calls, flat strict validation, and spending from one wallet. They are synthetic, not representative of every production game.

## Initial recorded baseline

GitHub-hosted Ubuntu runner, Luau 0.744, commit `6d89a12dc663fbebb9e06f2c8a8e9a07d8d93d77`, [CI run 50094236963](https://github.com/Atif9988/Drayce-development/actions/runs/50094236963), 2026-12-17. Exact CPU model was not captured. These are observed values for this run, not a performance guarantee.

| Workload (10,000 operations) | Median ms | Median net heap delta KiB |
| --- | ---: | ---: |
| TableUtils.DeepCopy | 7.700 | -30.0 |
| Signal.Fire (10 listeners) | 3.213 | -18.0 |
| RateLimiter.Allow | 1.954 | 1.0 |
| Retry.Run (success) | 1.219 | 0.0 |
| DataValidator.Validate | 5.132 | -24.0 |
| ResourceManager.Spend | 1.753 | 1.0 |

No comparison against v0.2.0 was run; no speedup is claimed.
