# Security and validation report

Date: 2026-12-31

* `make test-cpu`: PASS.
* AddressSanitizer/UndefinedBehaviorSanitizer CPU test: PASS.
* Gitleaks: PASS, no leaks found in the repository history.
* Semgrep: BLOCKED by the installed runtime's empty CA trust anchors; no
  findings are claimed.
* Trivy filesystem scan: BLOCKED because the vulnerability database could not
  be downloaded with the current credentials/network; no clean dependency
  result is claimed.
* Native Metal target: compiles and links. Runtime test reports SKIP because
  the process cannot obtain a usable Metal device/runtime queue; no GPU
  execution result is claimed.

The unresolved scanner and Metal-environment blockers prevent release-grade
publication. They are environmental blockers, not waived findings.
