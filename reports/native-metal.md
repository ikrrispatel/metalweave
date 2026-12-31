# Native Metal validation

The minimal diagnostic was run both in the restricted environment and in the
host Terminal context.

Sandbox result:

```text
device=unavailable
```

Host Terminal result:

```text
device=available name=Apple M4 Pro
queue=available
shader=compiled
execution=complete output=42
```

MetalWeave integration validation in the host Terminal then passed element-wise
add, irregular 127×193×241 tiled FP32 GEMM, and hierarchical reduction against
the independent CPU oracle. The measured benchmark uses nine repetitions and
two warmups with synchronous end-to-end calls, including output allocation:

| Workload | Backend | p50 | p95 |
|---|---|---:|---:|
| 127×193×241 GEMM | CPU reference | 0.504 ms | 0.541 ms |
| 127×193×241 GEMM | Metal tiled | 0.494 ms | 0.688 ms |
| 1,048,576-element sum | CPU reference | 0.529 ms | 0.568 ms |
| 1,048,576-element sum | Metal hierarchical | 0.883 ms | 1.003 ms |

These are local observations on one Apple M4 Pro, not universal speedup claims.
The Metal reduction includes GPU partial reduction plus synchronized host
finalization, so it is not a pure GPU kernel-time comparison.
