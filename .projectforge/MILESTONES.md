# MetalWeave acceptance ledger

| ID | Milestone | Applicable | Dependencies | Applicability rationale | Validation command/evidence | Commit | Status | Commit rationale |
|---|---|---|---|---|---|---|---|---|
| M01 | State, selection and research | yes |  | extension classification and reference audit | test -s references/REFERENCE_ANALYSIS.md && test -s .projectforge/PLAN.md | `3af60267df83fdbe6b68969bd7283dd07ae8729d` | verified | shared bootstrap commit; events record evidence |
| M02 | CPU arrays and independent algorithms | yes | M01 | CPU oracle for all bounded primitives | make test-cpu | `3af60267df83fdbe6b68969bd7283dd07ae8729d` | verified | shared bootstrap commit; events record evidence |
| M03 | Native Metal device and kernels | yes | M02 | direct MSL execution if the host exposes a device | make test; runtime blocker recorded in reports/security.md | `0aee50947a9141c45997a9c737c5479cd94e9f3f` | verified | shared validation commit; M03–M05 are inseparable build/evidence outputs |
| M04 | Graph and resource safety | yes | M02 | dependency, cycle and limit checks | make test-cpu; ASan/UBSan test | `0aee50947a9141c45997a9c737c5479cd94e9f3f` | verified | shared validation commit; M03–M05 are inseparable build/evidence outputs |
| M05 | Benchmark corpus and crossover | yes | M03 | reproducible synchronized JSON timings | make benchmark && test -s reports/benchmark.json | `0aee50947a9141c45997a9c737c5479cd94e9f3f` | verified | shared validation commit; M03–M05 are inseparable build/evidence outputs |
| M06 | Security, review, docs and release | yes | M04,M05 | scans, independent review and human publication review | make test && gitleaks detect --source . --no-banner --redact; Semgrep and Trivy blocked as documented | `4c39a9fc38413c4e256cdbe1ab31099d14a4f1dd` | committed | release verification remains blocked by environment and human review |

Non-applicable for the bounded first release: FP16, multi-device execution,
distributed scheduling, CUDA, neural-network training, and production traces.
