# Decisions

* 2026-12-31: Use an unranked extension because rank 34 lacks native GPU scope.
* 2026-12-31: Use C++20 plus Objective-C++/MSL; no CMake dependency is required.
* 2026-12-31: Keep CPU references independent and make GPU timing synchronous.
* 2026-12-31: Treat Metal source compilation as a runtime/build capability and
  report failure rather than claiming CPU fallback as GPU execution.
* 2026-12-31: The graph builder is append-only by contract; dependency checks
  reject forward edges, while execution still rejects multiple terminal nodes.
  Metal benchmark timings cache pipelines and include synchronized allocation
  and submission overhead, so they are end-to-end observations.
