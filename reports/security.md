# Security and validation report

Date: 2026-12-31

* `make test-cpu`: PASS.
* AddressSanitizer/UndefinedBehaviorSanitizer CPU test: PASS.
* Gitleaks: PASS, no leaks found in the repository history.
* Semgrep: PASS outside the restricted sandbox, 0 findings across 25 tracked
  files.
* Trivy filesystem scan: PASS outside the restricted sandbox; no secrets were
  found and no supported language files were present for vulnerability scanning.
* Native Metal target: compiles and links. Inside the restricted Codex sandbox,
  `MTLCreateSystemDefaultDevice()` returned nil. A narrowly scoped Terminal run
  outside that sandbox discovered the Apple M4 Pro, created a command queue,
  compiled a runtime shader, and executed a kernel successfully. This is an
  environment boundary, not a shader or queue defect.

The restricted sandbox remains unable to expose Metal, but host-terminal native
execution is now verified. Publication still requires the mandatory human
review and GitHub authentication.
