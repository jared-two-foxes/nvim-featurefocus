---
task_id: 20
title: Symbol history navigation
phase: 5
priority: medium
dependencies: 10,19
---
## Description
Symbol history tracking with back/forward navigation.
## Acceptance Criteria
- record_symbol appends to circular buffer
- back()/forward() navigate history
- Max size from config (default 50)
- Consecutive duplicates deduplicated
- back() at start = no-op, forward() at end = no-op
