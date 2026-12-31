# Interview exercises

1. Explain why a 16×16 tiled GEMM reuses values in threadgroup memory and why
   the two barriers are both required. Reproduce it with `make test` and compare
   against the scalar CPU oracle.
2. Explain why a floating-point reduction may differ by a few ulps when the
   tree shape changes. Construct mixed-sign inputs and report absolute error.
3. Measure a small dispatch-bound workload and a larger matrix. Explain why
   synchronized end-to-end latency can leave the CPU ahead even when a resident
   GPU kernel is faster.
4. Remove the FMA chain fusion boundary and write down which aliasing or shape
   preconditions would be violated. The first release exposes only explicit
   element-wise operations; it does not claim a general tensor compiler.
5. Describe the difference between logical algorithmic bytes and physical
   memory-bus traffic. Use the benchmark metadata to identify which quantity
   is actually measured.
