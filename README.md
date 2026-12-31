# MetalWeave

MetalWeave is a bounded, hardware-aware parallel compute engine for Apple
Silicon. It implements the algorithms and dispatch policy directly in C++20,
Objective-C++, and Metal Shading Language instead of wrapping MLX, PyTorch, or
Metal Performance Shaders.

The project is intentionally narrow: FP32 arrays, safe contiguous matrices,
element-wise expressions, reductions, prefix scans, sorting, and a small
dependency-checked execution graph. The CPU backend is the correctness oracle;
the Metal backend is used only when a real Metal device and pipeline are
available.

## Build and run

On Apple Silicon with Xcode Command Line Tools:

```sh
make test
make run
make benchmark
```

The CPU-only test target is portable to Linux with `make test-cpu`. Metal
execution is reported separately from CPU fallback. `make benchmark` writes
machine-readable results to `reports/benchmark.json`.

## Design

* `include/metalweave/` — checked array, graph, and backend contracts.
* `src/cpu_backend.cpp` — independent scalar/reference algorithms.
* `src/metal_backend.mm` — Metal device, command queue, pipeline, dispatch,
  synchronization, and resource lifetime handling.
* `kernels/metalweave.metal` — naive and tiled GEMM, element-wise FMA,
  hierarchical reduction, and scan kernels.
* `tools/metalweave.cpp` — reproducible correctness and benchmark CLI.

The first benchmark corpus is deliberately bounded for a 24 GiB Apple M4 Pro:
deterministic FP32 inputs, an irregular 127×193×241 GEMM, and a 1,048,576-
element reduction. Larger square GEMM sizes remain a follow-up experiment,
not an unmeasured claim. Results are observations on the recorded machine, not
claims about all Apple GPUs.

## License and provenance

MetalWeave is MIT licensed. The implementation is original. The reference
audit in `references/REFERENCE_ANALYSIS.md` records the licenses and design
influences of MLX, llama.cpp, tinygrad, Triton, CUTLASS, Halide, ArrayFire,
TVM, Futhark, CCCL, google/benchmark, and Metal FlashAttention. No source
files from those projects are copied into this repository.
