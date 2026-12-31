# Resume evidence

Draft bullets, pending native GPU evidence and independent review:

* Built a bounded C++20/Metal compute engine with independent FP32 CPU
  references for matrix multiplication, reductions, scans, sorting, element-
  wise operations, and dependency-checked execution graphs.
* Implemented boundary-safe Metal kernels for tiled GEMM, element-wise add,
  hierarchical reduction, and scan with synchronized command-buffer completion;
  host-terminal validation executed the M4 Pro path and recorded both positive
  correctness and negative crossover evidence.
* Added deterministic benchmark metadata, sanitizer coverage, Gitleaks checks,
  and a 127×193×241 CPU-reference workload whose measured p50 was recorded in
  `reports/benchmark.json`.

ATS keywords: C++20, Objective-C++, Metal Shading Language, Apple Silicon,
GPU compute, SIMD, threadgroup memory, tiled matrix multiplication, parallel
reduction, prefix scan, execution graph, numerical validation, benchmarking,
resource safety.
