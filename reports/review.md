# Independent review

Two fresh-context read-only reviews were completed on 2026-12-31: one focused
on numerical/graph correctness and one on Metal/resource safety.

Findings remediated before this report:

* Tiled GEMM now uses rounded full threadgroups and group-derived global
  coordinates for irregular dimensions.
* Graph execution chooses a unique terminal node instead of the last-added
  node, and rejects multiple terminal outputs.
* Matmul output, Metal dispatch counts, dimensions, and Metal buffers share
  explicit configured bounds; 32-bit narrowing is rejected.
* Shape overflow, invalid shapes, known-answer GEMM, and sanitizer tests were
  added.
* Objective-C++ is compiled with ARC; pipeline/function failure paths have
  safe diagnostics; SIMD width is read from a compute pipeline state.
* Irregular 17×19 · 19×23 GEMM is now part of the native regression test,
  pipelines are cached outside timed calls, reduction threadgroup capacity is
  checked, and CI compiles the native Metal target on macOS.

Remaining limitations: the restricted Codex process cannot obtain a usable
Metal device, while the host Terminal context can; the latter supplied the
native correctness and benchmark evidence in `reports/native-metal.md`.
Semgrep and Trivy now pass outside the restricted sandbox. The first release
does not claim universal GPU speedups, physical bandwidth, occupancy, or hosted
GPU validation.
