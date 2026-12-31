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

Remaining limitations: the current process cannot obtain a usable Metal
device/runtime queue, so GPU numerical agreement and performance remain
unverified. Semgrep and Trivy are environmental blockers documented in
`reports/security.md`. The first release does not claim GPU speedups, physical
bandwidth, occupancy, or hosted GPU validation.
