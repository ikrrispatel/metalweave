# Reference analysis

Audit date: 2026-12-31. The references informed algorithm selection and
measurement vocabulary only; no source code is copied.

| Reference | License observed | Relevant design | MetalWeave differentiation |
|---|---|---|---|
| [MLX](https://github.com/ml-explore/mlx) | MIT | Apple-Silicon array framework and lazy graph execution | No dependency on MLX; bounded eager engine and independent kernels |
| [metal-flash-attention](https://github.com/philipturner/metal-flash-attention) | MIT | Runtime Metal compilation and attention tiling | General-purpose bounded primitives, not attention-only |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | MIT with documented third-party notices | Portable C/C++ backends including Metal | No model runtime or copied backend; isolated compute laboratory |
| [tinygrad](https://github.com/tinygrad/tinygrad) | MIT | Minimal tensor graph and scheduling concepts | Static C++ contracts and explicit resource checks |
| [Triton](https://github.com/triton-lang/triton) | MIT | Kernel DSL and tile-oriented GPU programming | Direct MSL, no compiler/runtime dependency |
| [CUTLASS](https://github.com/NVIDIA/cutlass) | BSD-3-Clause | Tiled GEMM and reusable GPU primitives | Apple Metal implementation, not CUDA or CUTLASS code |
| [Halide](https://github.com/halide/Halide) | MIT | Separation of algorithm and schedule | Bounded hand-authored schedule with measurable dispatch costs |
| [ArrayFire](https://github.com/arrayfire/arrayfire) | BSD-3-Clause | Multi-backend array APIs | Single-platform, inspectable Metal path |
| [TVM](https://github.com/apache/tvm) | Apache-2.0 | Graph lowering and scheduling | No general compiler claim; small dependency-checked graph |
| [google/benchmark](https://github.com/google/benchmark) | Apache-2.0 | Repetition and benchmark discipline | No dependency; JSON CLI with fixed corpus metadata |
| [Futhark](https://github.com/diku-dk/futhark) | BSD-2-Clause | Work-efficient parallel scans/reductions | Direct MSL kernels and CPU oracle |
| [NVIDIA/cccl](https://github.com/NVIDIA/cccl) | Apache-2.0 | Parallel primitives | Algorithms are independently implemented for Metal |

Apple's [compute-pass documentation](https://developer.apple.com/documentation/metal/compute-passes)
and [threadgroup guidance](https://developer.apple.com/documentation/metal/creating-threads-and-threadgroups)
are the platform sources for command encoding, barriers, SIMD groups and
threadgroup memory. The implementation treats device limits as runtime facts,
not assumed constants.
