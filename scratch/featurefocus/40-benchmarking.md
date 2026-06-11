---
task_id: 40
title: Performance benchmarking + edge case hardening
phase: 9
priority: low
dependencies: all
---
## Description
Benchmark on 5000-line 100-symbol file. Edge case hardening.
## Acceptance Criteria
- Benchmark measures resolve, decoration, fold, export times
- Edge cases: empty file, no symbols, long single line, unicode, rapid toggle
- Under 5 seconds total
