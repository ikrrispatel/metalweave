# Decisions

* 2026-12-31: Use an unranked extension because rank 34 lacks native GPU scope.
* 2026-12-31: Use C++20 plus Objective-C++/MSL; no CMake dependency is required.
* 2026-12-31: Keep CPU references independent and make GPU timing synchronous.
* 2026-12-31: Treat Metal source compilation as a runtime/build capability and
  report failure rather than claiming CPU fallback as GPU execution.
