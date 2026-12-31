# Status

Phase: published release / recovery reconciliation

Completed: state reconciliation, extension classification, hardware preflight,
reference/license audit, initial CPU engine, Metal kernels and build harness.

Milestones M01 and M02 are verified at commit
`3af60267df83fdbe6b68969bd7283dd07ae8729d`; M03–M05 are verified at
`0aee50947a9141c45997a9c737c5479cd94e9f3f`.

Current evidence: Apple M4 Pro, 12 CPU cores, 16-core GPU, 24 GiB unified
memory, macOS 27.0.1, Metal SDK 27.0, Apple Clang 21. CMake is unavailable;
the repository uses a Makefile. Native GitHub authentication for `ikrrispatel`
is valid in the host Terminal context. The public repository, v0.1.0 release,
and protected profile synchronization are complete.

The restricted sandbox returns no Metal device. A narrowly scoped host Terminal
run now proves native device discovery, queue creation, runtime shader
compilation, and kernel execution; see `reports/native-metal.md`. Host-native
MetalWeave tests pass for add, irregular tiled GEMM, and hierarchical reduction.
Matched CPU/Metal measurements are recorded in `reports/benchmark.json`.

Independent numerical and Metal reviews completed; material findings were
remediated. Hosted branch CI run 53007132346 and v0.1.0 tag CI run 53007215150
passed on published commit `b5440371e5ad003ff5239bc94140f6f203b3fa04`. The
owner-approved publication review is recorded in `reports/release-review.md`.
Native Metal, Semgrep, Trivy, Gitleaks, and sanitizer evidence remain available
with their documented limitations.

## Milestone checkpoints
- M01 -> planned; evidence=none; commit=pending
- M02 -> planned; evidence=none; commit=pending
- M03 -> planned; evidence=none; commit=pending
- M04 -> planned; evidence=none; commit=pending
- M05 -> planned; evidence=none; commit=pending
- M06 -> planned; evidence=none; commit=pending
- M01 -> in_progress; evidence=none; commit=pending
- M01 -> implemented; evidence=none; commit=pending
- M01 -> validated; evidence=test -s references/REFERENCE_ANALYSIS.md && test -s .projectforge/PLAN.md; commit=pending
- M02 -> in_progress; evidence=none; commit=pending
- M02 -> implemented; evidence=none; commit=pending
- M02 -> validated; evidence=make test-cpu; commit=pending
- M01 -> committed; evidence=none; commit=3af60267df83fdbe6b68969bd7283dd07ae8729d
- M01 -> verified; evidence=test -s references/REFERENCE_ANALYSIS.md && test -s .projectforge/PLAN.md; commit=3af60267df83fdbe6b68969bd7283dd07ae8729d
- M02 -> committed; evidence=none; commit=3af60267df83fdbe6b68969bd7283dd07ae8729d
- M02 -> verified; evidence=make test-cpu; commit=3af60267df83fdbe6b68969bd7283dd07ae8729d
- M03 -> in_progress; evidence=none; commit=pending
- M04 -> in_progress; evidence=none; commit=pending
- M05 -> in_progress; evidence=none; commit=pending
- M03 -> implemented; evidence=none; commit=pending
- M03 -> validated; evidence=make test (Metal target compiles; runtime reports SKIP because no usable device/queue); commit=pending
- M04 -> implemented; evidence=none; commit=pending
- M04 -> validated; evidence=make test-cpu && clang++ -fsanitize=address,undefined ... && /tmp/metalweave-sanitize --test; commit=pending
- M05 -> implemented; evidence=none; commit=pending
- M05 -> validated; evidence=make benchmark && test -s reports/benchmark.json; commit=pending
- M03 -> committed; evidence=none; commit=0aee50947a9141c45997a9c737c5479cd94e9f3f
- M03 -> verified; evidence=make test; commit=0aee50947a9141c45997a9c737c5479cd94e9f3f
- M04 -> committed; evidence=none; commit=0aee50947a9141c45997a9c737c5479cd94e9f3f
- M04 -> verified; evidence=make test-cpu; commit=0aee50947a9141c45997a9c737c5479cd94e9f3f
- M05 -> committed; evidence=none; commit=0aee50947a9141c45997a9c737c5479cd94e9f3f
- M05 -> verified; evidence=make benchmark; commit=0aee50947a9141c45997a9c737c5479cd94e9f3f
- M06 -> in_progress; evidence=none; commit=pending
- M06 -> implemented; evidence=none; commit=pending
- M06 -> validated; evidence=make test && gitleaks detect --source . --no-banner --redact; Semgrep and Trivy blocked as documented; commit=pending
- M06 -> committed; evidence=none; commit=4c39a9fc38413c4e256cdbe1ab31099d14a4f1dd
- M06 -> verified; evidence=hosted branch CI 53007132346; v0.1.0 tag CI 53007215150; GitHub release; protected profile sync; recovery reconciliation; commit=b5440371e5ad003ff5239bc94140f6f203b3fa04
- M06 -> verified; evidence=make test; make benchmark; security scans; hosted CI 53007132346 and 53007215150; v0.1.0 release; profile sync d985caa; recovery reconciliation; commit=b5440371e5ad003ff5239bc94140f6f203b3fa04
