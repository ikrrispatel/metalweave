# MetalWeave acceptance ledger

| ID | Milestone | Applicable | Dependencies | Applicability rationale | Validation command/evidence | Commit | Status | Commit rationale |
|---|---|---|---|---|---|---|---|---|
| M01 | State, selection and research | yes |  | extension classification and reference audit | test -s references/REFERENCE_ANALYSIS.md && test -s .projectforge/PLAN.md | pending | planned |  |
| M02 | CPU arrays and independent algorithms | yes | M01 | CPU oracle for all bounded primitives | make test-cpu | pending | planned |  |
| M03 | Native Metal device and kernels | yes | M02 | direct MSL execution if the host exposes a device | make test | pending | planned |  |
| M04 | Graph and resource safety | yes | M02 | dependency, cycle and limit checks | make test-cpu | pending | planned |  |
| M05 | Benchmark corpus and crossover | yes | M03 | reproducible synchronized JSON timings | make benchmark && test -s reports/benchmark.json | pending | planned |  |
| M06 | Security, review, docs and release | yes | M04,M05 | scans, independent review and human publication review | make test && git diff --check | pending | planned |  |

Non-applicable for the bounded first release: FP16, multi-device execution,
distributed scheduling, CUDA, neural-network training, and production traces.
