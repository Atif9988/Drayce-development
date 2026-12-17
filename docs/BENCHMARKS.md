# Benchmark methodology

From the repository root with Luau 0.744 installed, run:

```sh
luau benchmarks/run.luau
```

Each case runs 10,000 operations, one warm-up and five measured trials. The harness reports median elapsed milliseconds and median net Lua heap change in KiB (gcinfo). Net heap change is affected by garbage collection and can be negative; it is not peak memory or allocation volume. Timing includes workload setup where shown, assertions and host overhead.

Compare only runs with the same Luau version, hardware, operating system and workload. Record the commit and environment. CI runs this as an informational smoke check; no fixed wall-clock performance threshold or claim of speedup. Real Roblox client/server performance and long-running memory behavior require separate profiling.

The six workloads are deep copy of a small nested graph, firing ten listeners, a single-key rate-limit burst, successful retry calls, flat strict validation, and spending from one wallet. They are synthetic, not representative of every production game.
