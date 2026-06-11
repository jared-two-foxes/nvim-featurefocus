---
task_id: 12
title: Symbol tree navigation
phase: 2
priority: high
dependencies: 08
---
## Description
Add symbol tree retrieval and navigation (next/prev symbol).
## Acceptance Criteria
- get_symbol_tree converts documentSymbol response to tree with parent/children
- get_next_symbol/get_prev_symbol wrap at file boundaries
- Works with both hierarchical (v3.16+) and flat responses
