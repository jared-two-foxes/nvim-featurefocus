---
task_id: 10
title: Implement reference gathering on focus
phase: 2
priority: high
dependencies: 08,09
---
## Description
When symbol focused, auto-gather references and callers.
## Acceptance Criteria
- focus_symbol(bufnr,symbol) returns {focused, references, callers}
- Caches per (bufnr, symbol_name)
- Cache invalidated on TextChanged
- Cache max 20 entries, LRU eviction
